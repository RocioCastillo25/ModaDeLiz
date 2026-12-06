import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/models/app_notification.dart';
import '../../data/repositories/notificacion_repository.dart';
import '../../data/repositories/transfer_failure.dart';

/// Estado visible del centro de avisos.
enum NotificacionesStatus { idle, loading, data, empty, error }

/// ViewModel único de los avisos: mantiene el indicador de no leídos de la
/// pantalla principal y la lista del centro de avisos. No conoce widgets.
///
/// El servidor es la única fuente de los avisos: la lista se reemplaza con lo
/// que devuelve y el contador sale de su resumen, así un mismo cambio de
/// estado no puede verse dos veces.
class NotificacionesViewModel extends ChangeNotifier {
  NotificacionesViewModel(
    this._repository, {
    this.interval = const Duration(seconds: 30),
  });

  final NotificacionRepository _repository;

  /// Cada cuánto se consulta el resumen mientras la app está en primer plano.
  final Duration interval;

  int? _unread;
  List<AppNotification> _items = const [];
  NotificacionesStatus _status = NotificacionesStatus.idle;
  String? _errorMessage;
  Timer? _timer;
  bool _started = false;
  bool _disposed = false;
  int _summaryRequestId = 0;
  int _listRequestId = 0;

  /// Avisos sin leer, o `null` si todavía no se sabe (nunca un número falso).
  int? get unread => _unread;

  /// Número para el indicador: 0 si no hay avisos o no se sabe.
  int get badgeCount => _unread ?? 0;

  List<AppNotification> get items => _items;
  NotificacionesStatus get status => _status;
  String? get errorMessage => _errorMessage;

  /// Empieza a consultar (al iniciar sesión).
  Future<void> start() async {
    _started = true;
    _schedule();
    await refreshSummary();
  }

  /// Deja de consultar (al cerrar sesión).
  void stop() {
    _started = false;
    _cancel();
  }

  /// La app pasó a segundo plano: se detiene la consulta periódica.
  void pause() => _cancel();

  /// La app volvió a primer plano: consulta de inmediato y retoma el ciclo.
  void resume() {
    if (!_started) return;
    _schedule();
    refreshSummary();
  }

  void _schedule() {
    _cancel();
    _timer = Timer.periodic(interval, (_) => refreshSummary());
  }

  void _cancel() {
    _timer?.cancel();
    _timer = null;
  }

  /// Consulta cuántos avisos hay sin leer. Si falla, conserva el último valor.
  Future<void> refreshSummary() async {
    final requestId = ++_summaryRequestId;
    try {
      final count = await _repository.unreadCount();
      if (requestId != _summaryRequestId) return;
      if (_unread != count) {
        _unread = count;
        _notify();
      }
    } on TransferFailure {
      // Se conserva el último valor válido (o ninguno).
    } catch (_) {
      // Igual que arriba: el indicador nunca muestra un número inventado.
    }
  }

  /// Carga la lista del centro de avisos.
  Future<void> loadList() async {
    final requestId = ++_listRequestId;
    if (_items.isEmpty) {
      _status = NotificacionesStatus.loading;
      _errorMessage = null;
      _notify();
    }
    try {
      final list = await _repository.list();
      if (requestId != _listRequestId) return;
      _items = _withoutDuplicates(list);
      _errorMessage = null;
      _status = _items.isEmpty
          ? NotificacionesStatus.empty
          : NotificacionesStatus.data;
    } on TransferFailure catch (failure) {
      if (requestId != _listRequestId) return;
      _fail(failure.message);
    } catch (_) {
      if (requestId != _listRequestId) return;
      _fail(const TransferFailure(TransferFailureType.server).message);
    }
    _notify();
  }

  /// Se conserva el primer aviso de cada identificador, en el orden recibido.
  List<AppNotification> _withoutDuplicates(List<AppNotification> list) {
    final seen = <int>{};
    return [
      for (final notification in list)
        if (seen.add(notification.id)) notification,
    ];
  }

  void _fail(String message) {
    if (_items.isEmpty) {
      _errorMessage = message;
      _status = NotificacionesStatus.error;
    }
  }

  /// Abre un aviso: lo marca como leído (con un cambio local inmediato) y
  /// devuelve el traspaso relacionado, o `null` si no tiene. Si falla al
  /// marcarlo, revierte el cambio pero igual devuelve el traspaso.
  Future<int?> open(AppNotification notification) async {
    if (!notification.read) {
      final previousItems = _items;
      final previousUnread = _unread;
      _items = [
        for (final item in _items)
          item.id == notification.id ? item.copyWith(read: true) : item,
      ];
      if (_unread != null && _unread! > 0) _unread = _unread! - 1;
      _notify();
      try {
        await _repository.markRead(notification.id);
      } on Object {
        _items = previousItems;
        _unread = previousUnread;
        _notify();
      }
    }
    return notification.transferId;
  }

  /// Marca todos los avisos como leídos.
  Future<void> markAllRead() async {
    try {
      await _repository.markAllRead();
      _items = [for (final item in _items) item.copyWith(read: true)];
      _unread = 0;
      _notify();
    } on TransferFailure {
      // Se conserva lo que ya se veía.
    } catch (_) {
      // Igual que arriba.
    }
  }

  /// Limpia todo el estado y detiene la consulta (al cerrar sesión).
  void reset() {
    _summaryRequestId++;
    _listRequestId++;
    stop();
    _unread = null;
    _items = const [];
    _status = NotificacionesStatus.idle;
    _errorMessage = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _summaryRequestId++;
    _listRequestId++;
    _cancel();
    super.dispose();
  }
}
