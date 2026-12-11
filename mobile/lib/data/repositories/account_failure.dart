/// Motivos por los que falla una operación de cuenta. No incluyen detalles técnicos.
enum AccountFailureType {
  currentPasswordInvalid,
  weakPassword,
  notAllowed,
  network,
  server,
}

/// Error tipado que lanzan los repositorios de cuenta.
class AccountFailure implements Exception {
  const AccountFailure(this.type);

  final AccountFailureType type;

  @override
  String toString() => 'AccountFailure(${type.name})';
}
