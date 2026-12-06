import '../../core/network/api_exception.dart';
import '../models/app_notification.dart';
import '../models/transfer.dart';
import '../services/notification_service.dart';
import '../services/transfer_service.dart';
import 'notificacion_repository.dart';
import 'transfer_failure.dart';
import 'traspaso_repository.dart';

/// Ejecuta [action] y traduce los errores de red a [TransferFailure].
Future<T> _guard<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on ApiException catch (error) {
    throw TransferFailure.fromApi(error);
  }
}

/// Traspasos contra la API real.
class ApiTraspasoRepository implements TraspasoRepository {
  ApiTraspasoRepository(this._service);

  final TransferService _service;

  @override
  Future<List<Transfer>> list({TransferStatus? status}) => _guard(() async {
    final dtos = await _service.list(status: status);
    return [for (final dto in dtos) dto.toModel()];
  });

  @override
  Future<Transfer> getById(int id) =>
      _guard(() async => (await _service.fetch(id)).toModel());

  @override
  Future<Transfer> request(TransferRequest request) =>
      _guard(() async => (await _service.request(request)).toModel());
}

/// Avisos contra la API real.
class ApiNotificacionRepository implements NotificacionRepository {
  ApiNotificacionRepository(this._service);

  final NotificationService _service;

  @override
  Future<int> unreadCount() => _guard(_service.unreadCount);

  @override
  Future<List<AppNotification>> list() => _guard(() async {
    final dtos = await _service.list();
    return [for (final dto in dtos) dto.toModel()];
  });

  @override
  Future<AppNotification> markRead(int id) =>
      _guard(() async => (await _service.markRead(id)).toModel());

  @override
  Future<int> markAllRead() => _guard(_service.markAllRead);
}
