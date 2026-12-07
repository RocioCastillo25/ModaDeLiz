import 'package:flutter/foundation.dart';

import '../../data/models/transfer.dart';
import '../../data/repositories/transfer_failure.dart';
import '../../data/repositories/traspaso_repository.dart';

/// Estado visible de la lista: cargando, con datos, vacío o con error.
enum MisSolicitudesStatus { loading, data, empty, error }

/// Qué lista se muestra.
enum TransferListMode {
  /// Solo las solicitudes que hizo el usuario.
  mine,

  /// Todo lo que la API entrega al usuario: para un gerente, los traspasos de
  /// su sucursal como origen o destino.
  branch,
}

/// ViewModel de la lista de traspasos ("Mis solicitudes" y "Traspasos de mi
/// sucursal"). No conoce widgets.
class MisSolicitudesViewModel extends ChangeNotifier {
  MisSolicitudesViewModel(
    this._transfers, {
    required this.userId,
    required this.mode,
  });

  final TraspasoRepository _transfers;

  /// Identificador del usuario de la sesión (`User.id`).
  final String userId;
  final TransferListMode mode;

  MisSolicitudesStatus _status = MisSolicitudesStatus.loading;
  List<Transfer> _items = const [];
  TransferStatus? _statusFilter;
  String? _errorMessage;
  String? _refreshError;
  int _requestId = 0;
  bool _disposed = false;

  MisSolicitudesStatus get status => _status;

  /// Traspasos que se muestran, los más recientes primero.
  List<Transfer> get items => _items;
  TransferStatus? get statusFilter => _statusFilter;
  String? get errorMessage => _errorMessage;

  /// Mensaje de un fallo al actualizar cuando ya había datos en pantalla.
  String? get refreshError => _refreshError;

  /// Carga la lista con el filtro actual.
  Future<void> load() async {
    final id = ++_requestId;
    final hadData = _items.isNotEmpty;
    if (!hadData) {
      _status = MisSolicitudesStatus.loading;
      _errorMessage = null;
      _notify();
    }
    _refreshError = null;
    try {
      final all = await _transfers.list(status: _statusFilter);
      if (id != _requestId) return;
      final visible = [
        for (final transfer in all)
          if (mode == TransferListMode.branch || transfer.isRequestedBy(userId))
            transfer,
      ]..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
      _items = visible;
      _errorMessage = null;
      _status = visible.isEmpty
          ? MisSolicitudesStatus.empty
          : MisSolicitudesStatus.data;
    } on TransferFailure catch (failure) {
      if (id != _requestId) return;
      _onError(failure.message, hadData);
    } catch (_) {
      if (id != _requestId) return;
      _onError(const TransferFailure(TransferFailureType.server).message, hadData);
    }
    _notify();
  }

  void _onError(String message, bool hadData) {
    if (hadData) {
      _refreshError = message;
      _status = MisSolicitudesStatus.data;
    } else {
      _items = const [];
      _errorMessage = message;
      _status = MisSolicitudesStatus.error;
    }
  }

  /// Aplica o quita el filtro por estado y vuelve a cargar.
  Future<void> setStatus(TransferStatus? status) {
    _statusFilter = status;
    // Al cambiar de filtro se vuelve a mostrar "cargando" y no se reutilizan
    // los datos del filtro anterior.
    _items = const [];
    return load();
  }

  /// Vuelve a pedir la lista (jalar para actualizar).
  Future<void> refresh() => load();

  /// Reintenta tras un error.
  Future<void> retry() => load();

  void clearRefreshError() {
    if (_refreshError == null) return;
    _refreshError = null;
    _notify();
  }

  /// Limpia todo el estado (por ejemplo, al cerrar sesión).
  void reset() {
    _requestId++;
    _items = const [];
    _statusFilter = null;
    _errorMessage = null;
    _refreshError = null;
    _status = MisSolicitudesStatus.loading;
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
