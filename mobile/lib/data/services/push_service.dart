/// Resultado de pedir el permiso de notificaciones al sistema.
enum PushPermission { granted, denied, unavailable }

/// Notificaciones push del teléfono (Adapter sobre el servicio de mensajería).
/// Las pantallas y los ViewModels nunca importan la librería de mensajería.
abstract class PushService {
  /// `false` si esta compilación no tiene servicio de mensajería (sin
  /// Firebase configurado). Con `false` la app no ofrece activar el push.
  bool get isAvailable;

  /// Pregunta al sistema por el permiso de notificaciones. Solo se llama
  /// después de explicar su uso.
  Future<PushPermission> requestPermission();

  /// Token del teléfono, o `null` si el servicio no está disponible.
  Future<String?> getToken();

  /// Se emite el identificador del traspaso cuando se toca una notificación
  /// (con la app en segundo plano o cerrada).
  Stream<int> get openedTransfers;

  Future<void> dispose();
}

/// Versión por defecto, sin servicio de mensajería: la app sigue con los
/// avisos dentro de ella y no muestra ningún error.
class NoopPushService implements PushService {
  const NoopPushService();

  @override
  bool get isAvailable => false;

  @override
  Future<PushPermission> requestPermission() async => PushPermission.unavailable;

  @override
  Future<String?> getToken() async => null;

  @override
  Stream<int> get openedTransfers => const Stream<int>.empty();

  @override
  Future<void> dispose() async {}
}
