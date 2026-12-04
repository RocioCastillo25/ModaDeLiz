import '../models/app_notification.dart';

/// Único punto de acceso a los avisos para los ViewModels. Lanza
/// `TransferFailure`.
abstract class NotificacionRepository {
  /// Cuántos avisos sin leer tiene el usuario.
  Future<int> unreadCount();

  /// Avisos del usuario, más recientes primero.
  Future<List<AppNotification>> list();

  /// Marca un aviso como leído y devuelve su valor actualizado.
  Future<AppNotification> markRead(int id);

  /// Marca todos los avisos como leídos y devuelve cuántos marcó.
  Future<int> markAllRead();
}
