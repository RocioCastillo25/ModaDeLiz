import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';

/// Registro del teléfono en el servidor para recibir push.
abstract class PushRegistrationRepository {
  /// Registra el token del teléfono. Devuelve `false` si el servidor aún no
  /// soporta push (404) o si no se pudo registrar; nunca lanza error, porque
  /// el push es un extra y la app sigue con los avisos dentro de ella.
  Future<bool> register(String token);

  /// Da de baja el token (al cerrar sesión). Idempotente y sin errores.
  Future<void> unregister(String token);
}

/// Contra la API real (propuesta: `POST /dispositivos` y
/// `DELETE /dispositivos/{token}`, ver `contracts/push-dispositivos-propuesta.md`).
/// El token del teléfono nunca se imprime ni se registra en bitácoras.
class ApiPushRegistrationRepository implements PushRegistrationRepository {
  ApiPushRegistrationRepository(this._client);

  final ApiClient _client;

  @override
  Future<bool> register(String token) async {
    try {
      await _client.post(
        '/dispositivos',
        data: {'token': token, 'plataforma': 'android'},
      );
      return true;
    } on ApiException {
      return false;
    }
  }

  @override
  Future<void> unregister(String token) async {
    try {
      await _client.delete('/dispositivos/${Uri.encodeComponent(token)}');
    } on ApiException {
      // Idempotente: un token desconocido o un fallo de red no es un error.
    }
  }
}

/// Simulada: guarda los tokens en memoria.
class MockPushRegistrationRepository implements PushRegistrationRepository {
  final Set<String> tokens = {};

  /// Para probar un servidor sin soporte de push.
  bool supported = true;

  @override
  Future<bool> register(String token) async {
    if (!supported) return false;
    tokens.add(token);
    return true;
  }

  @override
  Future<void> unregister(String token) async {
    tokens.remove(token);
  }
}
