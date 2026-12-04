import '../models/transfer.dart';

/// Único punto de acceso a los traspasos para los ViewModels.
///
/// Tiene una implementación real y otra simulada. Lanza `TransferFailure`.
abstract class TraspasoRepository {
  /// Traspasos visibles para el usuario (la API aplica la visibilidad por rol),
  /// más recientes primero. Con [status] filtra por estado.
  Future<List<Transfer>> list({TransferStatus? status});

  /// Detalle de un traspaso (`notFound` si no existe o no es visible).
  Future<Transfer> getById(int id);

  /// Registra una solicitud y devuelve el traspaso creado en estado
  /// `requested`. Fallos: `insufficientStock`, `forbidden`, `invalid`,
  /// `notFound`, `network` y `server`.
  Future<Transfer> request(TransferRequest request);
}
