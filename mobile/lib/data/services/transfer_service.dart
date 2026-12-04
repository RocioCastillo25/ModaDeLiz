import '../../core/network/api_client.dart';
import '../dto/traspaso_dto.dart';
import '../models/transfer.dart';
import '../repositories/transfer_failure.dart';

/// Llamadas HTTP de traspasos, según `docs/openapi.yaml`. El token lo agrega
/// el interceptor. El cambio de estado (`PATCH /traspasos/{id}/estado`) no se
/// usa: es de la web.
class TransferService {
  TransferService(this._client);

  final ApiClient _client;

  /// `GET /traspasos`. La API aplica la visibilidad por rol. Con [status]
  /// filtra por estado; sin él no envía el parámetro.
  Future<List<TransferDto>> list({TransferStatus? status}) async {
    final list = await _client.getList(
      '/traspasos',
      query: {if (status != null) 'estado': status.apiName},
    );
    return list
        .whereType<Map<String, dynamic>>()
        .map(TransferDto.fromJson)
        .toList();
  }

  /// `GET /traspasos/{id}`.
  Future<TransferDto> fetch(int id) async {
    final json = await _client.get('/traspasos/$id');
    return TransferDto.fromJson(json);
  }

  /// `POST /traspasos`. No envía el destino: la API lo toma del usuario.
  Future<TransferDto> request(TransferRequest request) async {
    final origin = int.tryParse(request.originBranchId);
    if (origin == null) {
      throw const TransferFailure(TransferFailureType.invalid);
    }
    final json = await _client.post(
      '/traspasos',
      data: {
        'idSucursalOrigen': origin,
        'detalle': [
          for (final line in request.lines)
            {
              'idPrenda': line.prendaId,
              'talla': line.size,
              'color': line.color,
              'cantidad': line.quantity,
            },
        ],
      },
    );
    return TransferDto.fromJson(json);
  }
}
