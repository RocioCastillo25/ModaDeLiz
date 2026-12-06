/// Configuración de la app tomada del entorno de compilación.
///
/// Se define al compilar o ejecutar con `--dart-define`, por ejemplo:
/// `flutter run --dart-define=USE_MOCK=false
///   --dart-define=API_BASE_URL=https://api.ejemplo.com/api/v1
///   --dart-define=KEYCLOAK_BASE_URL=https://id.ejemplo.com`.
/// No se usan archivos `.env` ni se guardan direcciones en el repositorio.
class AppConfig {
  const AppConfig._();

  /// Dirección base de la API REST (por ejemplo `https://.../api/v1`).
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.invalid',
  );

  /// Dirección base de Keycloak, sin la ruta del realm.
  static const String keycloakBaseUrl = String.fromEnvironment(
    'KEYCLOAK_BASE_URL',
    defaultValue: 'https://keycloak.invalid',
  );

  /// Realm y cliente definidos en `docs/openapi.yaml`.
  static const String keycloakRealm = 'checklizz';
  static const String keycloakClientId = 'checklizz-app';

  /// Dirección del endpoint de token de Keycloak.
  static String keycloakTokenUrl([String base = keycloakBaseUrl]) =>
      '$base/realms/$keycloakRealm/protocol/openid-connect/token';

  /// Versión que se muestra en la ayuda. Se define al compilar con
  /// `--dart-define=APP_VERSION=...`, con el mismo valor que `--build-name`.
  static const String appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: 'desarrollo',
  );

  /// Si es `true`, la app usa repositorios simulados (datos de ejemplo).
  /// Mientras la API no esté disponible, el valor por defecto es `true`.
  static const bool useMock = bool.fromEnvironment(
    'USE_MOCK',
    defaultValue: true,
  );

  /// Revisa la configuración de una compilación que usa el sistema real.
  ///
  /// Devuelve `null` si es válida, o un mensaje en español, sin repetir las
  /// direcciones, si falta algo. Con datos de ejemplo no se exige nada.
  /// Acepta `http://` y `https://`: la entrega local usa HTTP con la IP de
  /// la computadora de la tienda.
  static String? deliveryProblem({
    required bool useMock,
    required String apiBaseUrl,
    required String keycloakBaseUrl,
  }) {
    if (useMock) return null;
    if (!_isUsableAddress(apiBaseUrl)) {
      return 'La dirección del sistema (API) no está configurada.';
    }
    if (!_isUsableAddress(keycloakBaseUrl)) {
      return 'La dirección del inicio de sesión (Keycloak) no está configurada.';
    }
    return null;
  }

  static bool _isUsableAddress(String value) {
    final text = value.trim();
    if (text.isEmpty) return false;
    final uri = Uri.tryParse(text);
    if (uri == null) return false;
    if (uri.scheme != 'http' && uri.scheme != 'https') return false;
    if (uri.host.isEmpty || uri.host.endsWith('.invalid')) return false;
    // No se aceptan credenciales dentro de la dirección.
    return uri.userInfo.isEmpty;
  }
}
