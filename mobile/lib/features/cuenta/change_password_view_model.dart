import 'package:flutter/foundation.dart';

import '../../data/repositories/account_failure.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/services/connectivity_service.dart';
import '../auth/session_view_model.dart';
import 'password_rules.dart';

/// Estado visible del cambio de contraseña.
enum ChangePasswordStatus { idle, loading, success }

/// Errores que puede mostrar el cambio de contraseña.
enum ChangePasswordError {
  emptyFields,
  weakPassword,
  sameAsCurrent,
  mismatch,
  currentInvalid,
  notAllowed,
  noConnection,
  serviceUnavailable,
}

/// ViewModel del cambio de contraseña. No conoce widgets.
///
/// Al terminar bien, cierra la sesión: la persona entra con la contraseña nueva.
class ChangePasswordViewModel extends ChangeNotifier {
  ChangePasswordViewModel(this._repository, this._connectivity, this._session);

  final AccountRepository _repository;
  final ConnectivityService _connectivity;
  final SessionViewModel _session;

  ChangePasswordStatus _status = ChangePasswordStatus.idle;
  ChangePasswordError? _error;

  ChangePasswordStatus get status => _status;
  ChangePasswordError? get error => _error;

  /// El botón se deshabilita mientras hay una operación en curso.
  bool get canSubmit => _status != ChangePasswordStatus.loading;

  /// Intenta cambiar la contraseña. Ignora envíos mientras hay uno en curso.
  Future<void> submit(String current, String next, String confirm) async {
    if (!canSubmit) return;
    if (current.isEmpty || next.isEmpty || confirm.isEmpty) {
      return _fail(ChangePasswordError.emptyFields);
    }
    if (!PasswordRules(next).isValid) {
      return _fail(ChangePasswordError.weakPassword);
    }
    if (next == current) return _fail(ChangePasswordError.sameAsCurrent);
    if (next != confirm) return _fail(ChangePasswordError.mismatch);

    _status = ChangePasswordStatus.loading;
    _error = null;
    notifyListeners();

    if (!await _connectivity.isOnline()) {
      return _fail(ChangePasswordError.noConnection);
    }
    try {
      await _repository.changePassword(current: current, next: next);
    } on AccountFailure catch (failure) {
      return _fail(_map(failure.type));
    } catch (_) {
      return _fail(ChangePasswordError.serviceUnavailable);
    }
    _status = ChangePasswordStatus.success;
    notifyListeners();
    await _session.logoutAfterPasswordChange();
  }

  ChangePasswordError _map(AccountFailureType type) {
    switch (type) {
      case AccountFailureType.currentPasswordInvalid:
        return ChangePasswordError.currentInvalid;
      case AccountFailureType.weakPassword:
        return ChangePasswordError.weakPassword;
      case AccountFailureType.notAllowed:
        return ChangePasswordError.notAllowed;
      case AccountFailureType.network:
        return ChangePasswordError.noConnection;
      case AccountFailureType.server:
        return ChangePasswordError.serviceUnavailable;
    }
  }

  void _fail(ChangePasswordError error) {
    _status = ChangePasswordStatus.idle;
    _error = error;
    notifyListeners();
  }
}
