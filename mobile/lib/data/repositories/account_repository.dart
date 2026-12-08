/// Único punto de acceso a las operaciones de cuenta para los ViewModels:
/// pedir una cuenta, pedir ayuda con la contraseña y cambiarla.
///
/// Tiene una implementación real (contra la API, según
/// `docs/propuesta-contrasenas.md`) y otra simulada.
abstract class AccountRepository {
  /// Avisa a la administradora que alguien olvidó su contraseña. No revela si
  /// el usuario existe. Lanza `AccountFailure` si no se pudo enviar.
  Future<void> requestPasswordReset(String username);

  /// Envía una solicitud de cuenta nueva para que la administradora la apruebe.
  /// No crea ninguna cuenta. Lanza `AccountFailure` si no se pudo enviar.
  Future<void> requestAccount({
    required String fullName,
    required String email,
    required String branchName,
  });

  /// Cambia la contraseña del usuario con sesión iniciada.
  Future<void> changePassword({required String current, required String next});
}
