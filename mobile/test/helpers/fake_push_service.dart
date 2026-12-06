import 'dart:async';

import 'package:checklizz/data/services/push_service.dart';

/// Servicio de push falso para pruebas: el permiso, el token y las
/// notificaciones tocadas se controlan a mano.
class FakePushService implements PushService {
  FakePushService({
    this.available = true,
    this.permission = PushPermission.granted,
    this.token = 'token-de-prueba',
  });

  bool available;
  PushPermission permission;
  String? token;

  int permissionRequests = 0;
  int tokenRequests = 0;
  bool disposed = false;

  final StreamController<int> _opened = StreamController<int>.broadcast();

  @override
  bool get isAvailable => available;

  @override
  Future<PushPermission> requestPermission() async {
    permissionRequests++;
    return permission;
  }

  @override
  Future<String?> getToken() async {
    tokenRequests++;
    return token;
  }

  @override
  Stream<int> get openedTransfers => _opened.stream;

  /// Simula que la persona tocó la notificación de un traspaso.
  void tapNotification(int transferId) => _opened.add(transferId);

  @override
  Future<void> dispose() async {
    disposed = true;
    await _opened.close();
  }
}
