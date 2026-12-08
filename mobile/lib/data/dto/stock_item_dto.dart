import '../models/stock_item.dart';
import '../repositories/catalog_failure.dart';

/// Existencia tal como la entrega la API (`id_sucursal`, `talla`, `cantidad`...).
class StockItemDto {
  const StockItemDto({
    required this.id,
    required this.branchId,
    required this.branchName,
    required this.size,
    required this.color,
    required this.quantity,
  });

  final int id;
  final int branchId;
  final String branchName;
  final String size;
  final String color;
  final int quantity;

  /// Crea el DTO desde el JSON. Si falta un dato, falla con
  /// [CatalogFailureType.server].
  ///
  /// La respuesta de una venta devuelve la fila de inventario sin el nombre de
  /// la sucursal; en ese caso se pasa `requireBranchName: false` y el nombre
  /// queda vacío para que quien llama lo complete.
  factory StockItemDto.fromJson(
    Map<String, dynamic> json, {
    bool requireBranchName = true,
  }) {
    final id = json['id'];
    final branchId = json['id_sucursal'];
    final rawBranchName = json['sucursal'];
    final String? branchName = rawBranchName is String
        ? rawBranchName
        : (requireBranchName ? null : '');
    final size = json['talla'];
    final color = json['color'];
    final quantity = json['cantidad'];
    if (id is! num ||
        branchId is! num ||
        branchName is! String ||
        size is! String ||
        color is! String ||
        quantity is! num) {
      throw const CatalogFailure(CatalogFailureType.server);
    }
    return StockItemDto(
      id: id.toInt(),
      branchId: branchId.toInt(),
      branchName: branchName,
      size: size,
      color: color,
      quantity: quantity.toInt() < 0 ? 0 : quantity.toInt(),
    );
  }

  /// Adapter: convierte el DTO en el modelo [StockItem].
  StockItem toModel() => StockItem(
    id: id,
    branchId: branchId.toString(),
    branchName: branchName,
    size: size,
    color: color,
    quantity: quantity,
  );
}
