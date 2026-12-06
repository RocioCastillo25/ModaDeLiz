import 'package:flutter/foundation.dart';

import '../../data/models/branch.dart';
import '../../data/models/prenda_ficha.dart';
import '../../data/models/stock_item.dart';
import '../../data/models/transfer.dart';
import '../../data/repositories/prenda_repository.dart';
import '../../data/repositories/transfer_failure.dart';
import '../../data/repositories/traspaso_repository.dart';
import '../../data/services/connectivity_service.dart';

/// Pasos de la solicitud de traspaso.
enum SolicitudStatus {
  /// Se elige el origen y se arman las líneas.
  editing,

  /// Se muestra el resumen para confirmar.
  confirming,

  /// La solicitud se está enviando; el botón queda deshabilitado.
  submitting,

  /// La API aceptó la solicitud.
  done,

  /// Falló el envío (sin conexión, permiso o servicio); se puede reintentar.
  error,

  /// La API rechazó por existencia insuficiente en el origen.
  insufficient,
}

/// Una línea de la solicitud: una talla y un color con su cantidad escrita.
class SolicitudLine {
  const SolicitudLine({
    required this.stockId,
    required this.size,
    required this.color,
    this.text = '',
    this.touched = false,
  });

  final int stockId;
  final String size;
  final String color;

  /// Lo que se escribió en el campo de cantidad.
  final String text;

  /// Si ya se escribió algo; el error solo se muestra después de escribir.
  final bool touched;

  SolicitudLine withText(String value) => SolicitudLine(
    stockId: stockId,
    size: size,
    color: color,
    text: value,
    touched: true,
  );
}

/// ViewModel de la solicitud de traspaso desde la ficha. No conoce widgets.
///
/// Solo valida lo mínimo (cantidades enteras positivas, líneas sin repetir,
/// al menos una y como máximo 50). La regla de la existencia la aplica la API:
/// ante un rechazo se consulta la ficha y se informa la existencia vigente. El
/// destino nunca se envía: la API lo toma de la sesión.
class SolicitudViewModel extends ChangeNotifier {
  SolicitudViewModel(
    this._transfers,
    this._prendas,
    this._connectivity, {
    required this._ficha,
    required this.ownBranchId,
  });

  final TraspasoRepository _transfers;
  final PrendaRepository _prendas;
  final ConnectivityService _connectivity;

  /// Sucursal del usuario, tomada de la sesión: es el destino.
  final String? ownBranchId;

  PrendaFicha _ficha;
  String? _origin;
  String? _pendingOrigin;
  final List<SolicitudLine> _lines = [];
  SolicitudStatus _status = SolicitudStatus.editing;
  String? _notice;
  String? _errorMessage;
  Transfer? _result;
  PrendaFicha? _latestFicha;
  bool _disposed = false;

  SolicitudStatus get status => _status;
  Transfer? get result => _result;
  String? get errorMessage => _errorMessage;

  /// Aviso breve (por ejemplo, una combinación repetida).
  String? get notice => _notice;

  /// Ficha vigente consultada tras un rechazo por existencia insuficiente.
  PrendaFicha? get latestFicha => _latestFicha;

  /// Prenda de la que se piden las piezas.
  String get prendaName => _ficha.prenda.description;

  /// Sucursal de origen elegida (`Branch.id`).
  String? get origin => _origin;

  /// Origen que se quiere elegir y espera confirmación porque ya hay líneas.
  String? get pendingOrigin => _pendingOrigin;

  String? get originName => _branchName(_origin);

  /// Nombre de la sucursal del usuario (el destino), si la ficha lo conoce.
  String get destinationName => _branchName(ownBranchId) ?? 'tu sucursal';

  List<SolicitudLine> get lines => List.unmodifiable(_lines);

  /// Sucursales con piezas de la prenda, sin la del usuario.
  List<Branch> get origins {
    final byId = <String, Branch>{};
    for (final item in _ficha.stock) {
      if (item.quantity <= 0 || item.branchId == ownBranchId) continue;
      byId.putIfAbsent(
        item.branchId,
        () => Branch(id: item.branchId, name: item.branchName),
      );
    }
    final list = byId.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  /// Combinaciones de talla y color del origen que todavía se pueden agregar.
  List<StockItem> get availableCombos {
    final origin = _origin;
    if (origin == null) return const [];
    return [
      for (final item in _ficha.stock)
        if (item.branchId == origin &&
            item.quantity > 0 &&
            !_lines.any((line) => line.stockId == item.id))
          item,
    ];
  }

  /// `true` si se puede agregar otra línea.
  bool get canAddMore =>
      _origin != null &&
      _lines.length < TransferRequest.maxLines &&
      availableCombos.isNotEmpty;

  /// Elige el origen. Si ya hay líneas y es otro origen, no cambia todavía:
  /// deja [pendingOrigin] para pedir confirmación y devuelve `false`.
  bool selectOrigin(String branchId) {
    if (_status != SolicitudStatus.editing) return false;
    if (!origins.any((branch) => branch.id == branchId)) return false;
    if (branchId == _origin) return true;
    if (_lines.isNotEmpty) {
      _pendingOrigin = branchId;
      _notify();
      return false;
    }
    _origin = branchId;
    _notice = null;
    _notify();
    return true;
  }

  /// Confirma el cambio de origen: la lista se vacía.
  void confirmOriginChange() {
    final pending = _pendingOrigin;
    if (pending == null) return;
    _origin = pending;
    _pendingOrigin = null;
    _lines.clear();
    _notice = null;
    _notify();
  }

  void cancelOriginChange() {
    _pendingOrigin = null;
    _notify();
  }

  /// Agrega una combinación del origen elegido. No repite la misma talla y
  /// color: si ya está, solo avisa.
  void addLine(StockItem item) {
    if (_status != SolicitudStatus.editing || _origin == null) return;
    if (item.branchId != _origin) return;
    if (_lines.any((line) => line.stockId == item.id)) {
      _notice = 'Esa talla y color ya está en la lista.';
      _notify();
      return;
    }
    if (_lines.length >= TransferRequest.maxLines) {
      _notice = 'Llegaste al máximo de ${TransferRequest.maxLines} líneas.';
      _notify();
      return;
    }
    _lines.add(
      SolicitudLine(stockId: item.id, size: item.size, color: item.color),
    );
    _notice = null;
    _notify();
  }

  void removeLine(int index) {
    if (_status != SolicitudStatus.editing) return;
    if (index < 0 || index >= _lines.length) return;
    _lines.removeAt(index);
    _notice = null;
    _notify();
  }

  void setQuantity(int index, String text) {
    if (index < 0 || index >= _lines.length) return;
    _lines[index] = _lines[index].withText(text);
    _notify();
  }

  /// Cantidad válida de una línea, o `null` si el texto no es un entero
  /// positivo.
  int? quantityOf(int index) => _parse(_lines[index].text).$1;

  /// Mensaje de la cantidad inválida de una línea. Solo aparece después de
  /// escribir.
  String? lineError(int index) {
    final line = _lines[index];
    return line.touched ? _parse(line.text).$2 : null;
  }

  /// Aviso (no bloquea) cuando se pide más de lo que se ve; decide la API.
  String? lineWarning(int index) {
    final value = quantityOf(index);
    final stock = _stockOf(_lines[index]);
    if (value == null || stock == null || value <= stock) return null;
    if (stock <= 0) return 'No quedan piezas de esta talla y color.';
    return stock == 1 ? 'Solo hay 1 pieza.' : 'Solo hay $stock piezas.';
  }

  /// `true` si se puede pasar a la confirmación.
  bool get canContinue =>
      _status == SolicitudStatus.editing &&
      _origin != null &&
      _lines.isNotEmpty &&
      _lines.length <= TransferRequest.maxLines &&
      List.generate(_lines.length, quantityOf).every((q) => q != null);

  /// `true` si se puede enviar. Se deshabilita mientras hay un envío en curso.
  bool get canSubmit =>
      _status == SolicitudStatus.confirming || _status == SolicitudStatus.error;

  /// Una línea por combinación, por ejemplo `Talla M · Rosa · 2 piezas`.
  List<String> get summaryLines => [
    for (var i = 0; i < _lines.length; i++)
      if (quantityOf(i) case final q?)
        'Talla ${_lines[i].size} · ${_lines[i].color} · $q ${q == 1 ? 'pieza' : 'piezas'}',
  ];

  void confirm() {
    if (!canContinue) return;
    _status = SolicitudStatus.confirming;
    _errorMessage = null;
    _notify();
  }

  void backToEditing() {
    if (_status == SolicitudStatus.submitting || _status == SolicitudStatus.done) {
      return;
    }
    _status = SolicitudStatus.editing;
    _errorMessage = null;
    _notify();
  }

  /// Envía la solicitud. Ignora toques mientras hay un envío en curso.
  Future<void> submit() async {
    if (!canSubmit) return;
    final origin = _origin;
    if (origin == null) return;
    final lines = <RequestLine>[];
    for (var i = 0; i < _lines.length; i++) {
      final quantity = quantityOf(i);
      if (quantity == null) return;
      lines.add(
        RequestLine(
          prendaId: _ficha.prenda.id,
          size: _lines[i].size,
          color: _lines[i].color,
          quantity: quantity,
        ),
      );
    }

    _status = SolicitudStatus.submitting;
    _errorMessage = null;
    _notify();

    try {
      if (!await _connectivity.isOnline()) {
        _fail(const TransferFailure(TransferFailureType.network).message);
        return;
      }
      _result = await _transfers.request(
        TransferRequest(originBranchId: origin, lines: lines),
      );
      _status = SolicitudStatus.done;
    } on TransferFailure catch (failure) {
      if (failure.type == TransferFailureType.insufficientStock) {
        await _onInsufficient();
      } else if (failure.type == TransferFailureType.network ||
          failure.type == TransferFailureType.server) {
        // La petición ya salió: puede que la solicitud sí se haya creado.
        // Nunca se reenvía sola; la persona la busca antes de volver a pedir.
        _fail(
          'No pudimos confirmar si se envió la solicitud. Revisa "Mis '
          'solicitudes" antes de volver a intentarlo.',
        );
        return;
      } else {
        _fail(failure.message);
        return;
      }
    } catch (_) {
      _fail(const TransferFailure(TransferFailureType.server).message);
      return;
    }
    _notify();
  }

  /// La API rechazó la solicitud: consulta la ficha para informar lo vigente.
  Future<void> _onInsufficient() async {
    var message = const TransferFailure(
      TransferFailureType.insufficientStock,
    ).message;
    try {
      final latest = await _prendas.getById(_ficha.prenda.id);
      _latestFicha = latest;
      _ficha = latest;
      final short = <String>[];
      for (var i = 0; i < _lines.length; i++) {
        final value = quantityOf(i);
        final stock = _stockOf(_lines[i]);
        if (value != null && stock != null && value > stock) {
          short.add(
            'Talla ${_lines[i].size} · ${_lines[i].color}: '
            '${stock <= 0 ? 'sin piezas' : 'hay $stock'}',
          );
        }
      }
      if (short.isNotEmpty) {
        message = 'No hay suficientes piezas en ${originName ?? 'el origen'}. '
            '${short.join('; ')}.';
      }
    } on Object {
      // Sin la ficha vigente se deja el aviso general.
    }
    _errorMessage = message;
    _status = SolicitudStatus.insufficient;
  }

  void _fail(String message) {
    _errorMessage = message;
    _status = SolicitudStatus.error;
    _notify();
  }

  int? _stockOf(SolicitudLine line) {
    for (final item in _ficha.stock) {
      if (item.id == line.stockId) return item.quantity;
    }
    return null;
  }

  String? _branchName(String? id) {
    if (id == null) return null;
    for (final item in _ficha.stock) {
      if (item.branchId == id) return item.branchName;
    }
    return null;
  }

  /// Interpreta el texto: devuelve la cantidad o el mensaje de error.
  (int?, String?) _parse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return (null, 'Escribe la cantidad.');
    if (!RegExp(r'^-?\d+$').hasMatch(text)) {
      return (null, 'Escribe un número entero.');
    }
    final value = int.tryParse(text);
    if (value == null) return (null, 'Escribe un número entero.');
    if (value <= 0) return (null, 'La cantidad debe ser mayor que cero.');
    return (value, null);
  }

  /// Limpia todo el estado (por ejemplo, al cerrar sesión).
  void reset() {
    _origin = null;
    _pendingOrigin = null;
    _lines.clear();
    _status = SolicitudStatus.editing;
    _notice = null;
    _errorMessage = null;
    _result = null;
    _latestFicha = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
