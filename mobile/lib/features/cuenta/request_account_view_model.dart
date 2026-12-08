import 'package:flutter/foundation.dart';

import '../../data/repositories/account_failure.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/services/connectivity_service.dart';

/// Estado visible de "Solicitar una cuenta".
enum RequestAccountStatus { idle, loading, sent }

/// Errores que puede mostrar la pantalla.
enum RequestAccountError { invalidData, noConnection, serviceUnavailable }

/// ViewModel de "Solicitar una cuenta". No crea ninguna cuenta: manda una
/// solicitud que la administradora aprueba desde la web. No conoce widgets.
class RequestAccountViewModel extends ChangeNotifier {
  RequestAccountViewModel(this._repository, this._connectivity);

  /// Sucursales de Moda de Lizz (`docs/project-context.md`).
  static const List<String> branchNames = [
    'Huauchinango',
    'Zacatlán',
    'Chignahuapan',
    'Ahuazotepec',
    'Xicotepec',
  ];

  final AccountRepository _repository;
  final ConnectivityService _connectivity;

  RequestAccountStatus _status = RequestAccountStatus.idle;
  RequestAccountError? _error;
  bool _nameMissing = false;
  bool _emailInvalid = false;
  bool _branchMissing = false;

  RequestAccountStatus get status => _status;
  RequestAccountError? get error => _error;
  bool get nameMissing => _nameMissing;
  bool get emailInvalid => _emailInvalid;
  bool get branchMissing => _branchMissing;
  bool get canSubmit => _status != RequestAccountStatus.loading;

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Envía la solicitud. Ignora envíos mientras hay uno en curso.
  Future<void> submit(String name, String email, String? branch) async {
    if (!canSubmit) return;
    _nameMissing = name.trim().isEmpty;
    _emailInvalid = !_emailPattern.hasMatch(email.trim());
    _branchMissing = branch == null || !branchNames.contains(branch);
    if (_nameMissing || _emailInvalid || _branchMissing) {
      return _fail(RequestAccountError.invalidData);
    }

    _status = RequestAccountStatus.loading;
    _error = null;
    notifyListeners();

    if (!await _connectivity.isOnline()) {
      return _fail(RequestAccountError.noConnection);
    }
    try {
      await _repository.requestAccount(
        fullName: name,
        email: email,
        branchName: branch!,
      );
    } on AccountFailure catch (failure) {
      return _fail(
        failure.type == AccountFailureType.network
            ? RequestAccountError.noConnection
            : RequestAccountError.serviceUnavailable,
      );
    } catch (_) {
      return _fail(RequestAccountError.serviceUnavailable);
    }
    _status = RequestAccountStatus.sent;
    notifyListeners();
  }

  void _fail(RequestAccountError error) {
    _status = RequestAccountStatus.idle;
    _error = error;
    notifyListeners();
  }
}
