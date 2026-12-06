import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/push_registration_repository.dart';
import '../../data/services/push_service.dart';

/// Recuerda la decisión de la persona sobre el push, para no insistir.
abstract class PushPromptStore {
  /// `null` si nunca se le explicó; `true` si aceptó; `false` si dijo "Ahora no".
  Future<bool?> choice();
  Future<void> saveChoice({required bool accepted});
}

/// En memoria: sirve para pruebas y como valor por defecto.
class InMemoryPushPromptStore implements PushPromptStore {
  bool? _choice;

  @override
  Future<bool?> choice() async => _choice;

  @override
  Future<void> saveChoice({required bool accepted}) async => _choice = accepted;
}

/// Estado del push visible para la pantalla principal.
enum PushStatus {
  /// Sin servicio de push o aún sin iniciar sesión: no se muestra nada.
  idle,

  /// Hay que explicar para qué sirve antes de pedir el permiso.
  needsExplanation,

  /// Registrando el teléfono.
  registering,

  /// Teléfono registrado: llegarán avisos al teléfono.
  active,

  /// La persona no quiso (o negó el permiso): solo avisos dentro de la app.
  declined,
}

/// ViewModel del push: explica, pide el permiso solo después de explicar,
/// registra el token al iniciar sesión, lo da de baja al cerrar sesión y
/// avisa cuando se toca una notificación. No conoce widgets.
class PushViewModel extends ChangeNotifier {
  PushViewModel(this._service, this._registration, this._store);

  final PushService _service;
  final PushRegistrationRepository _registration;
  final PushPromptStore _store;

  PushStatus _status = PushStatus.idle;
  String? _token;
  StreamSubscription<int>? _subscription;
  final StreamController<int> _opened = StreamController<int>.broadcast();
  bool _disposed = false;

  PushStatus get status => _status;

  /// Identificadores de traspasos cuyas notificaciones tocó la persona.
  Stream<int> get transferOpened => _opened.stream;

  /// Al iniciar sesión: si es la primera vez pide explicar; si ya se decidió
  /// antes, registra el teléfono en silencio.
  Future<void> start() async {
    if (!_service.isAvailable) {
      _set(PushStatus.idle);
      return;
    }
    _subscription ??= _service.openedTransfers.listen(_opened.add);
    switch (await _store.choice()) {
      case null:
        _set(PushStatus.needsExplanation);
      case true:
        await _registerIfAllowed();
      case false:
        _set(PushStatus.declined);
    }
  }

  /// La persona aceptó la explicación: ahora sí se pide el permiso.
  Future<void> accept() async {
    if (_status != PushStatus.needsExplanation) return;
    await _store.saveChoice(accepted: true);
    await _registerIfAllowed();
  }

  /// La persona no quiso por ahora; no se vuelve a preguntar.
  Future<void> decline() async {
    if (_status != PushStatus.needsExplanation) return;
    await _store.saveChoice(accepted: false);
    _set(PushStatus.declined);
  }

  Future<void> _registerIfAllowed() async {
    _set(PushStatus.registering);
    try {
      final permission = await _service.requestPermission();
      if (permission != PushPermission.granted) {
        _set(PushStatus.declined);
        return;
      }
      final token = await _service.getToken();
      if (token == null) {
        _set(PushStatus.declined);
        return;
      }
      _token = token;
      // Un `false` (servidor sin soporte) no es un error: se sigue sin push.
      await _registration.register(token);
      _set(PushStatus.active);
    } catch (_) {
      _set(PushStatus.declined);
    }
  }

  /// Al cerrar sesión: da de baja el teléfono. Debe llamarse antes de borrar
  /// la sesión, porque la baja necesita el token de acceso.
  Future<void> unregister() async {
    final token = _token;
    _token = null;
    if (token != null) {
      try {
        await _registration.unregister(token);
      } catch (_) {
        // Sin conexión: el servidor descarta los tokens inválidos por su cuenta.
      }
    }
    reset();
  }

  /// Limpia el estado y deja de escuchar las notificaciones tocadas.
  void reset() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    _token = null;
    _set(PushStatus.idle);
  }

  void _set(PushStatus status) {
    _status = status;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    unawaited(_opened.close());
    super.dispose();
  }
}
