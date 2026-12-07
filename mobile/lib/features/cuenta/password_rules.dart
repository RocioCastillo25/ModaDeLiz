/// Requisitos de una contraseña nueva: 8 caracteres, una mayúscula y un número.
///
/// Es una guía para quien escribe; la API valida la contraseña también
/// (ver `docs/propuesta-contrasenas.md`).
class PasswordRules {
  const PasswordRules(this.value);

  final String value;

  bool get hasMinLength => value.length >= 8;
  bool get hasUppercase => RegExp(r'[A-ZÁÉÍÓÚÑ]').hasMatch(value);
  bool get hasNumber => RegExp(r'\d').hasMatch(value);

  bool get isValid => hasMinLength && hasUppercase && hasNumber;
}
