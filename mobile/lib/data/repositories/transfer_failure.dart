import '../../core/network/api_exception.dart';

/// Motivos de fallo al consultar o solicitar traspasos y avisos.
enum TransferFailureType {
  network,
  server,
  notFound,
  insufficientStock,
  forbidden,
  invalid,
}

/// Error que ven los ViewModels de traspasos y avisos. Sin detalles técnicos.
class TransferFailure implements Exception {
  const TransferFailure(this.type);

  final TransferFailureType type;

  /// Traduce un error de red: 404 a `notFound`, 409 a `insufficientStock`,
  /// 403 a `forbidden`, 400 a `invalid`, sin conexión a `network` y 5xx a
  /// `server`.
  factory TransferFailure.fromApi(ApiException error) {
    switch (error.kind) {
      case ApiErrorKind.network:
        return const TransferFailure(TransferFailureType.network);
      case ApiErrorKind.forbidden:
        return const TransferFailure(TransferFailureType.forbidden);
      case ApiErrorKind.badRequest:
        if (error.statusCode == 404) {
          return const TransferFailure(TransferFailureType.notFound);
        }
        if (error.statusCode == 409) {
          return const TransferFailure(TransferFailureType.insufficientStock);
        }
        return const TransferFailure(TransferFailureType.invalid);
      case ApiErrorKind.unauthorized:
      case ApiErrorKind.server:
        return const TransferFailure(TransferFailureType.server);
    }
  }

  /// Mensaje en español para el usuario.
  String get message => switch (type) {
    TransferFailureType.network =>
      'No hay conexión. Revisa tu internet e inténtalo de nuevo.',
    TransferFailureType.server =>
      'No pudimos completar la operación. Inténtalo de nuevo.',
    TransferFailureType.notFound => 'No encontramos ese traspaso.',
    TransferFailureType.insufficientStock =>
      'No hay suficientes piezas en esa sucursal.',
    TransferFailureType.forbidden => 'No tienes permiso para esta acción.',
    TransferFailureType.invalid => 'Revisa los datos e inténtalo de nuevo.',
  };

  @override
  String toString() => 'TransferFailure(${type.name})';
}
