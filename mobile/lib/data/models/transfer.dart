/// Estado de un traspaso. El cambio de estado lo hace la API a partir de
/// acciones de la web; la app solo lo muestra.
enum TransferStatus {
  requested('SOLICITADO', 'Solicitado'),
  approved('APROBADO', 'Aprobado'),
  rejected('RECHAZADO', 'Rechazado'),
  inTransit('EN_CAMINO', 'En camino'),
  received('RECIBIDO', 'Recibido');

  const TransferStatus(this.apiName, this.label);

  /// Nombre que usa la API (`SOLICITADO`, `EN_CAMINO`...).
  final String apiName;

  /// Texto en español que ve el usuario.
  final String label;

  /// Convierte el nombre de la API; devuelve `null` si es desconocido.
  static TransferStatus? tryParse(String? value) {
    for (final status in TransferStatus.values) {
      if (status.apiName == value) return status;
    }
    return null;
  }
}

/// Una línea de un traspaso: prenda, talla, color y cantidad.
class TransferLine {
  const TransferLine({
    required this.prendaId,
    required this.barcode,
    required this.description,
    required this.size,
    required this.color,
    required this.quantity,
  });

  final int prendaId;
  final String barcode;

  /// Nombre de la prenda.
  final String description;
  final String size;
  final String color;

  /// Piezas pedidas. Mayor que cero.
  final int quantity;
}

/// Traspaso de piezas entre sucursales, tal como lo informa la API.
class Transfer {
  const Transfer({
    required this.id,
    required this.originBranchId,
    required this.originBranchName,
    required this.destinationBranchId,
    required this.destinationBranchName,
    required this.requesterId,
    required this.requesterName,
    required this.status,
    required this.requestedAt,
    required this.updatedAt,
    required this.lines,
    this.approverName,
  });

  final int id;

  /// Identificadores de sucursal como texto, igual que `Branch.id`.
  final String originBranchId;
  final String originBranchName;
  final String destinationBranchId;
  final String destinationBranchName;

  /// Identificador del usuario que solicitó; se compara con `User.id`.
  final String requesterId;
  final String requesterName;

  /// Quién lo aprobó; solo existe si ya se aprobó.
  final String? approverName;
  final TransferStatus status;
  final DateTime requestedAt;
  final DateTime updatedAt;
  final List<TransferLine> lines;

  /// Total de piezas de todas las líneas.
  int get totalPieces => lines.fold(0, (sum, line) => sum + line.quantity);

  /// `true` si el usuario con identificador [userId] hizo la solicitud.
  bool isRequestedBy(String userId) => requesterId == userId;

  /// Resumen de las prendas, por ejemplo `Blusa floral (2 líneas)`.
  String get summary {
    if (lines.isEmpty) return 'Sin prendas';
    final first = lines.first.description;
    return lines.length == 1 ? first : '$first (${lines.length} líneas)';
  }
}

/// Una línea de una solicitud nueva.
class RequestLine {
  const RequestLine({
    required this.prendaId,
    required this.size,
    required this.color,
    required this.quantity,
  });

  final int prendaId;
  final String size;
  final String color;

  /// Entero mayor que cero.
  final int quantity;
}

/// Lo que se envía al solicitar un traspaso. No lleva destino: la API lo toma
/// de la sucursal del usuario autenticado.
class TransferRequest {
  const TransferRequest({required this.originBranchId, required this.lines});

  /// Sucursal a la que se le piden las piezas (`Branch.id`).
  final String originBranchId;

  /// De 1 a 50 líneas, sin repetir la misma talla y color.
  final List<RequestLine> lines;

  /// Máximo de líneas que acepta la API.
  static const int maxLines = 50;
}
