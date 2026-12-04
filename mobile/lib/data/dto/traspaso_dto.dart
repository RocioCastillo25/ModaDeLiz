import '../models/transfer.dart';
import '../repositories/transfer_failure.dart';

/// Traspaso tal como lo entrega la API (`id_sucursal_origen`, `estado`...).
class TransferDto {
  const TransferDto({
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
  final int originBranchId;
  final String originBranchName;
  final int destinationBranchId;
  final String destinationBranchName;
  final int requesterId;
  final String requesterName;
  final String? approverName;
  final TransferStatus status;
  final DateTime requestedAt;
  final DateTime updatedAt;
  final List<TransferLine> lines;

  /// Crea el DTO desde el JSON. Si falta un dato o el estado es desconocido,
  /// falla con [TransferFailureType.server].
  factory TransferDto.fromJson(Map<String, dynamic> json) {
    const failure = TransferFailure(TransferFailureType.server);
    final id = json['id'];
    final originId = json['id_sucursal_origen'];
    final originName = json['sucursal_origen'];
    final destinationId = json['id_sucursal_destino'];
    final destinationName = json['sucursal_destino'];
    final requesterId = json['usuario_solicita'];
    final requesterName = json['solicitante'];
    final status = TransferStatus.tryParse(json['estado'] as String?);
    final requestedAt = DateTime.tryParse('${json['fecha_solicitud']}');
    final updatedAt =
        DateTime.tryParse('${json['fecha_actualizacion']}') ?? requestedAt;
    final rawLines = json['detalle'];
    if (id is! num ||
        originId is! num ||
        originName is! String ||
        destinationId is! num ||
        destinationName is! String ||
        requesterId is! num ||
        requesterName is! String ||
        status == null ||
        requestedAt == null ||
        updatedAt == null ||
        rawLines is! List) {
      throw failure;
    }
    final lines = <TransferLine>[];
    for (final entry in rawLines) {
      if (entry is! Map<String, dynamic>) throw failure;
      final prendaId = entry['id_prenda'];
      final description = entry['descripcion'];
      final size = entry['talla'];
      final color = entry['color'];
      final quantity = entry['cantidad'];
      if (prendaId is! num ||
          description is! String ||
          size is! String ||
          color is! String ||
          quantity is! num) {
        throw failure;
      }
      lines.add(
        TransferLine(
          prendaId: prendaId.toInt(),
          barcode: (entry['codigo_barras'] as String?) ?? '',
          description: description,
          size: size,
          color: color,
          quantity: quantity.toInt(),
        ),
      );
    }
    final approver = json['aprobador'];
    return TransferDto(
      id: id.toInt(),
      originBranchId: originId.toInt(),
      originBranchName: originName,
      destinationBranchId: destinationId.toInt(),
      destinationBranchName: destinationName,
      requesterId: requesterId.toInt(),
      requesterName: requesterName,
      approverName: (approver is String && approver.trim().isNotEmpty)
          ? approver
          : null,
      status: status,
      requestedAt: requestedAt,
      updatedAt: updatedAt,
      lines: lines,
    );
  }

  /// Adapter: convierte el DTO en el modelo [Transfer].
  Transfer toModel() => Transfer(
    id: id,
    originBranchId: originBranchId.toString(),
    originBranchName: originBranchName,
    destinationBranchId: destinationBranchId.toString(),
    destinationBranchName: destinationBranchName,
    requesterId: requesterId.toString(),
    requesterName: requesterName,
    approverName: approverName,
    status: status,
    requestedAt: requestedAt,
    updatedAt: updatedAt,
    lines: lines,
  );
}
