import '../../core/network/api_client.dart';
import '../dto/notificacion_dto.dart';
import '../repositories/transfer_failure.dart';

/// Llamadas HTTP de avisos, según `docs/openapi.yaml`.
class NotificationService {
  NotificationService(this._client);

  final ApiClient _client;

  /// `GET /notificaciones/resumen`: cuántos avisos sin leer hay.
  Future<int> unreadCount() async {
    final json = await _client.get('/notificaciones/resumen');
    final count = json['no_leidas'];
    if (count is! num) {
      throw const TransferFailure(TransferFailureType.server);
    }
    return count.toInt();
  }

  /// `GET /notificaciones`, más recientes primero.
  Future<List<NotificationDto>> list({
    bool onlyUnread = false,
    int limit = 50,
  }) async {
    final list = await _client.getList(
      '/notificaciones',
      query: {if (onlyUnread) 'soloNoLeidas': true, 'limite': limit},
    );
    return list
        .whereType<Map<String, dynamic>>()
        .map(NotificationDto.fromJson)
        .toList();
  }

  /// `PATCH /notificaciones/{id}/leida`.
  Future<NotificationDto> markRead(int id) async {
    final json = await _client.patch('/notificaciones/$id/leida');
    return NotificationDto.fromJson(json);
  }

  /// `POST /notificaciones/marcar-leidas`. Devuelve cuántos avisos marcó.
  Future<int> markAllRead() async {
    final json = await _client.post('/notificaciones/marcar-leidas');
    return (json['marcadas'] as num?)?.toInt() ?? 0;
  }
}
