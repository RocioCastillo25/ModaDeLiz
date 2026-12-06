import 'package:checklizz/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

String? _problem({
  bool useMock = false,
  String api = 'http://192.168.1.50:3000/api/v1',
  String keycloak = 'http://192.168.1.50:8080',
}) => AppConfig.deliveryProblem(
  useMock: useMock,
  apiBaseUrl: api,
  keycloakBaseUrl: keycloak,
);

void main() {
  group('Configuración de entrega', () {
    test('con datos de ejemplo no se exige configurar direcciones', () {
      expect(
        _problem(
          useMock: true,
          api: 'https://api.invalid',
          keycloak: 'https://keycloak.invalid',
        ),
        isNull,
      );
    });

    test('acepta direcciones http con la IP de la computadora (entrega local)', () {
      expect(_problem(), isNull);
    });

    test('también acepta direcciones https', () {
      expect(
        _problem(
          api: 'https://api.tienda.com/api/v1',
          keycloak: 'https://id.tienda.com',
        ),
        isNull,
      );
    });

    test('rechaza la dirección de la API vacía', () {
      expect(_problem(api: ''), isNotNull);
    });

    test('rechaza la dirección de Keycloak vacía', () {
      expect(_problem(keycloak: '   '), isNotNull);
    });

    test('rechaza las direcciones de marcador (.invalid)', () {
      expect(_problem(api: 'https://api.invalid'), isNotNull);
      expect(_problem(keycloak: 'https://keycloak.invalid'), isNotNull);
    });

    test('rechaza direcciones sin esquema http o https', () {
      expect(_problem(api: '192.168.1.50:3000/api/v1'), isNotNull);
      expect(_problem(keycloak: 'ftp://192.168.1.50'), isNotNull);
    });

    test('rechaza direcciones sin host', () {
      expect(_problem(api: 'http://'), isNotNull);
    });

    test('rechaza direcciones con usuario y contraseña incrustados', () {
      expect(_problem(api: 'http://admin:secreto@192.168.1.50:3000'), isNotNull);
    });

    test('el mensaje no revela las direcciones configuradas', () {
      final message = _problem(api: 'http://admin:secreto@192.168.1.50:3000')!;
      expect(message.contains('secreto'), isFalse,
          reason: 'el mensaje no debe repetir credenciales');
      expect(message.contains('192.168'), isFalse);
    });
  });
}
