import 'account_failure.dart';
import 'account_repository.dart';
import 'mock_auth_repository.dart';

/// Repositorio simulado de cuenta con DATOS DE PRUEBA.
///
/// No guarda nada: la contraseña de ejemplo del inicio de sesión sigue siendo
/// `demo1234` aunque se "cambie" aquí. Sirve para probar las pantallas.
class MockAccountRepository implements AccountRepository {
  MockAccountRepository({this.delay = const Duration(milliseconds: 400)});

  final Duration delay;

  /// Usuarios para los que se pidió recuperar la contraseña (solo pruebas).
  final List<String> resetRequests = [];

  /// Correos para los que se pidió una cuenta (solo pruebas).
  final List<String> accountRequests = [];

  @override
  Future<void> requestPasswordReset(String username) async {
    await Future<void>.delayed(delay);
    resetRequests.add(username.trim());
  }

  @override
  Future<void> requestAccount({
    required String fullName,
    required String email,
    required String branchName,
  }) async {
    await Future<void>.delayed(delay);
    accountRequests.add(email.trim());
  }

  @override
  Future<void> changePassword({
    required String current,
    required String next,
  }) async {
    await Future<void>.delayed(delay);
    if (current != MockAuthRepository.demoPassword) {
      throw const AccountFailure(AccountFailureType.currentPasswordInvalid);
    }
  }
}
