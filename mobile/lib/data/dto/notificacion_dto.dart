import '../models/app_notification.dart';
import '../repositories/transfer_failure.dart';

/// Aviso tal como lo entrega la API (`id_traspaso`, `creada_en`...).
class NotificationDto {
  const NotificationDto({
    required this.id,
    required this.type,
    required this.message,
    required this.read,
    required this.createdAt,
    this.transferId,
  });

  final int id;
  final int? transferId;
  final NotificationType type;
  final String message;
  final bool read;
  final DateTime createdAt;

  /// Crea el DTO desde el JSON. Si falta un dato obligatorio falla con
  /// [TransferFailureType.server]; un tipo desconocido se conserva.
  factory NotificationDto.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final message = json['mensaje'];
    final createdAt = DateTime.tryParse('${json['creada_en']}');
    if (id is! num || message is! String || createdAt == null) {
      throw const TransferFailure(TransferFailureType.server);
    }
    return NotificationDto(
      id: id.toInt(),
      transferId: (json['id_traspaso'] as num?)?.toInt(),
      type: NotificationType.parse(json['tipo'] as String?),
      message: message,
      read: json['leida'] == true,
      createdAt: createdAt,
    );
  }

  /// Adapter: convierte el DTO en el modelo [AppNotification].
  AppNotification toModel() => AppNotification(
    id: id,
    transferId: transferId,
    type: type,
    message: message,
    read: read,
    createdAt: createdAt,
  );
}
