/// Tipo de aviso de traspaso, según el contrato.
enum NotificationType {
  requested('TRASPASO_SOLICITADO'),
  approved('TRASPASO_APROBADO'),
  rejected('TRASPASO_RECHAZADO'),
  inTransit('TRASPASO_EN_CAMINO'),
  received('TRASPASO_RECIBIDO'),

  /// Un tipo que la app no conoce: el aviso se conserva con su mensaje.
  unknown('');

  const NotificationType(this.apiName);

  final String apiName;

  static NotificationType parse(String? value) {
    for (final type in NotificationType.values) {
      if (type != NotificationType.unknown && type.apiName == value) return type;
    }
    return NotificationType.unknown;
  }
}

/// Aviso para el usuario, por ejemplo un cambio de estado de su traspaso.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.message,
    required this.read,
    required this.createdAt,
    this.transferId,
  });

  /// Clave para evitar avisos duplicados.
  final int id;

  /// Traspaso relacionado; puede faltar.
  final int? transferId;
  final NotificationType type;
  final String message;
  final bool read;
  final DateTime createdAt;

  AppNotification copyWith({bool? read}) => AppNotification(
    id: id,
    transferId: transferId,
    type: type,
    message: message,
    read: read ?? this.read,
    createdAt: createdAt,
  );
}
