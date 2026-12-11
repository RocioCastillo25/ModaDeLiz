import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import 'account_failure.dart';
import 'account_repository.dart';

/// Repositorio de cuenta contra la API real. Usa los endpoints de
/// `docs/propuesta-contrasenas.md`, que aún no están en `docs/openapi.yaml`.
class ApiAccountRepository implements AccountRepository {
  ApiAccountRepository(this._client);

  final ApiClient _client;

  @override
  Future<void> requestPasswordReset(String username) => _send(
    () => _client.post(
      '/auth/recuperar-contrasena',
      data: {'usuario': username.trim()},
    ),
  );

  @override
  Future<void> requestAccount({
    required String fullName,
    required String email,
    required String branchName,
  }) => _send(
    () => _client.post(
      '/auth/solicitar-cuenta',
      data: {
        'nombre': fullName.trim(),
        'correo': email.trim(),
        'sucursal': branchName,
      },
    ),
  );

  @override
  Future<void> changePassword({required String current, required String next}) =>
      _send(
        () => _client.post(
          '/me/contrasena',
          data: {'actual': current, 'nueva': next},
        ),
      );

  Future<void> _send(Future<Object?> Function() request) async {
    try {
      await request();
    } on ApiException catch (error) {
      throw AccountFailure(_map(error));
    }
  }

  AccountFailureType _map(ApiException error) {
    if (error.kind == ApiErrorKind.network) return AccountFailureType.network;
    if (error.kind == ApiErrorKind.forbidden) return AccountFailureType.notAllowed;
    if (error.kind == ApiErrorKind.badRequest) {
      final code = (error.code ?? '').toLowerCase();
      if (code == 'contrasena_actual_incorrecta') {
        return AccountFailureType.currentPasswordInvalid;
      }
      if (code == 'contrasena_debil') return AccountFailureType.weakPassword;
    }
    return AccountFailureType.server;
  }
}
