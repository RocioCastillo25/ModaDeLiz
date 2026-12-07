import 'package:flutter/foundation.dart';

import '../../data/repositories/account_failure.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/services/connectivity_service.dart';

/// Estado visible de "Olvidé mi contraseña".
enum ForgotPasswordStatus { idle, loading, sent }

/// Errores que puede mostrar la pantalla.
enum ForgotPasswordError { emptyUsername, noConnection, serviceUnavailable }

/// ViewModel de "Olvidé mi contraseña": avisa a la administradora. No conoce widgets.
class ForgotPasswordViewModel extends ChangeNotifier {
  ForgotPasswordViewModel(this._repository, this._connectivity);

  final AccountRepository _repository;
  final ConnectivityService _connectivity;

  ForgotPasswordStatus _status = ForgotPasswordStatus.idle;
  ForgotPasswordError? _error;

  ForgotPasswordStatus get status => _status;
  ForgotPasswordError? get error => _error;
  bool get canSubmit => _status != ForgotPasswordStatus.loading;

  /// Envía el aviso. La respuesta es la misma exista o no el usuario.
  Future<void> submit(String username) async {
    if (!canSubmit) return;
    if (username.trim().isEmpty) return _fail(ForgotPasswordError.emptyUsername);

    _status = ForgotPasswordStatus.loading;
    _error = null;
    notifyListeners();

    if (!await _connectivity.isOnline()) {
      return _fail(ForgotPasswordError.noConnection);
    }
    try {
      await _repository.requestPasswordReset(username);
    } on AccountFailure catch (failure) {
      return _fail(
        failure.type == AccountFailureType.network
            ? ForgotPasswordError.noConnection
            : ForgotPasswordError.serviceUnavailable,
      );
    } catch (_) {
      return _fail(ForgotPasswordError.serviceUnavailable);
    }
    _status = ForgotPasswordStatus.sent;
    notifyListeners();
  }

  void _fail(ForgotPasswordError error) {
    _status = ForgotPasswordStatus.idle;
    _error = error;
    notifyListeners();
  }
}
