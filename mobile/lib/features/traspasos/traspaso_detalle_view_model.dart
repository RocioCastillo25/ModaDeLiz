import 'package:flutter/foundation.dart';

import '../../data/models/transfer.dart';
import '../../data/repositories/transfer_failure.dart';
import '../../data/repositories/traspaso_repository.dart';

/// Estado visible del detalle: cargando, con datos o con error.
enum DetalleStatus { loading, data, error }

/// ViewModel del detalle de un traspaso. Solo lectura: el cambio de estado lo
/// hace la web. No conoce widgets.
class TraspasoDetalleViewModel extends ChangeNotifier {
  TraspasoDetalleViewModel(this._transfers, {required this.id, Transfer? initial})
    : _transfer = initial,
      _status = initial == null ? DetalleStatus.loading : DetalleStatus.data;

  final TraspasoRepository _transfers;

  /// Identificador del traspaso.
  final int id;

  DetalleStatus _status;
  Transfer? _transfer;
  String? _errorMessage;
  String? _refreshError;
  int _requestId = 0;
  bool _disposed = false;

  DetalleStatus get status => _status;
  Transfer? get transfer => _transfer;
  String? get errorMessage => _errorMessage;
  String? get refreshError => _refreshError;

  /// El detalle nunca ofrece acciones sobre el estado (aprobar, rechazar,
  /// enviar o recibir): son de la web.
  bool get canChangeStatus => false;

  /// Carga (o vuelve a cargar) el detalle. Si ya había datos y falla, los
  /// conserva y deja el aviso en [refreshError].
  Future<void> load() async {
    final requestId = ++_requestId;
    final hadData = _transfer != null;
    if (!hadData) {
      _status = DetalleStatus.loading;
      _errorMessage = null;
      _notify();
    }
    _refreshError = null;
    try {
      final fresh = await _transfers.getById(id);
      if (requestId != _requestId) return;
      _transfer = fresh;
      _errorMessage = null;
      _status = DetalleStatus.data;
    } on TransferFailure catch (failure) {
      if (requestId != _requestId) return;
      _onError(failure.message, hadData);
    } catch (_) {
      if (requestId != _requestId) return;
      _onError(const TransferFailure(TransferFailureType.server).message, hadData);
    }
    _notify();
  }

  void _onError(String message, bool hadData) {
    if (hadData) {
      _refreshError = message;
      _status = DetalleStatus.data;
    } else {
      _errorMessage = message;
      _status = DetalleStatus.error;
    }
  }

  /// Vuelve a pedir el detalle (jalar para actualizar o "Reintentar").
  Future<void> refresh() => load();

  void clearRefreshError() {
    if (_refreshError == null) return;
    _refreshError = null;
    _notify();
  }

  /// Limpia todo el estado (por ejemplo, al cerrar sesión).
  void reset() {
    _requestId++;
    _transfer = null;
    _errorMessage = null;
    _refreshError = null;
    _status = DetalleStatus.loading;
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
