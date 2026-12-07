import 'dart:async';

import 'package:checklizz/core/security/in_memory_token_storage.dart';
import 'package:checklizz/data/models/user.dart';
import 'package:checklizz/data/repositories/account_failure.dart';
import 'package:checklizz/data/repositories/account_repository.dart';
import 'package:checklizz/data/repositories/mock_account_repository.dart';
import 'package:checklizz/data/repositories/mock_auth_repository.dart';
import 'package:checklizz/data/services/connectivity_service.dart';
import 'package:checklizz/features/auth/session_view_model.dart';
import 'package:checklizz/features/cuenta/change_password_view_model.dart';
import 'package:checklizz/features/cuenta/forgot_password_view_model.dart';
import 'package:checklizz/features/cuenta/password_rules.dart';
import 'package:checklizz/features/cuenta/request_account_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeConnectivity implements ConnectivityService {
  bool online = true;

  @override
  Future<bool> isOnline() async => online;
}

/// Repositorio de cuenta que cuenta llamadas y falla o espera según se pida.
class _CountingAccountRepository implements AccountRepository {
  _CountingAccountRepository({this.failure, this.gate});

  final AccountFailureType? failure;
  final Completer<void>? gate;
  int calls = 0;

  Future<void> _run() async {
    calls++;
    if (gate != null) await gate!.future;
    if (failure != null) throw AccountFailure(failure!);
  }

  @override
  Future<void> requestPasswordReset(String username) => _run();

  @override
  Future<void> requestAccount({
    required String fullName,
    required String email,
    required String branchName,
  }) => _run();

  @override
  Future<void> changePassword({required String current, required String next}) =>
      _run();
}

void main() {
  late _FakeConnectivity connectivity;

  setUp(() => connectivity = _FakeConnectivity());

  group('Requisitos de la contraseña', () {
    test('pide 8 caracteres, una mayúscula y un número', () {
      expect(const PasswordRules('Abcdefg1').isValid, isTrue);
      expect(const PasswordRules('abcdefg1').isValid, isFalse,
          reason: 'falta la mayúscula');
      expect(const PasswordRules('Abcdefgh').isValid, isFalse,
          reason: 'falta el número');
      expect(const PasswordRules('Abc1').isValid, isFalse,
          reason: 'es muy corta');
    });
  });

  group('Cambiar contraseña', () {
    late SessionViewModel session;
    late MockAccountRepository repository;
    late ChangePasswordViewModel vm;

    setUp(() async {
      final auth = MockAuthRepository(
        InMemoryTokenStorage(),
        delay: Duration.zero,
      );
      session = SessionViewModel(auth);
      session.onLoggedIn(
        await auth.login(
          MockAuthRepository.sellerUsername,
          MockAuthRepository.demoPassword,
        ),
      );
      repository = MockAccountRepository(delay: Duration.zero);
      vm = ChangePasswordViewModel(repository, connectivity, session);
    });

    test('no deja campos vacíos', () async {
      await vm.submit('', 'Nueva1234', 'Nueva1234');
      expect(vm.error, ChangePasswordError.emptyFields);
    });

    test('rechaza una contraseña nueva que no cumple los requisitos', () async {
      await vm.submit('demo1234', 'corta', 'corta');
      expect(vm.error, ChangePasswordError.weakPassword);
    });

    test('rechaza una contraseña nueva igual a la actual', () async {
      await vm.submit('Demo1234', 'Demo1234', 'Demo1234');
      expect(vm.error, ChangePasswordError.sameAsCurrent);
    });

    test('rechaza una confirmación distinta', () async {
      await vm.submit('demo1234', 'Nueva1234', 'Nueva12345');
      expect(vm.error, ChangePasswordError.mismatch);
    });

    test('avisa si la contraseña actual no es correcta y no cierra la sesión',
        () async {
      await vm.submit('otra-clave', 'Nueva1234', 'Nueva1234');
      expect(vm.error, ChangePasswordError.currentInvalid);
      expect(session.status, SessionStatus.authenticated);
    });

    test('sin internet no envía nada y lo avisa', () async {
      connectivity.online = false;
      await vm.submit('demo1234', 'Nueva1234', 'Nueva1234');
      expect(vm.error, ChangePasswordError.noConnection);
    });

    test('al cambiarla cierra la sesión con el aviso de contraseña actualizada',
        () async {
      await vm.submit('demo1234', 'Nueva1234', 'Nueva1234');
      expect(vm.status, ChangePasswordStatus.success);
      expect(session.status, SessionStatus.unauthenticated);
      expect(session.notice, SessionNotice.passwordChanged);
    });

    test('no permite el doble envío mientras hay uno en curso', () async {
      final gate = Completer<void>();
      final counting = _CountingAccountRepository(gate: gate);
      final slow = ChangePasswordViewModel(counting, connectivity, session);
      final first = slow.submit('demo1234', 'Nueva1234', 'Nueva1234');
      await Future<void>.delayed(Duration.zero);
      expect(slow.canSubmit, isFalse);
      await slow.submit('demo1234', 'Nueva1234', 'Nueva1234');
      gate.complete();
      await first;
      expect(counting.calls, 1, reason: 'el segundo envío se ignoró');
    });

    test('traduce las fallas de la API a mensajes sin detalles técnicos', () async {
      final casos = {
        AccountFailureType.weakPassword: ChangePasswordError.weakPassword,
        AccountFailureType.notAllowed: ChangePasswordError.notAllowed,
        AccountFailureType.network: ChangePasswordError.noConnection,
        AccountFailureType.server: ChangePasswordError.serviceUnavailable,
      };
      for (final caso in casos.entries) {
        final failing = ChangePasswordViewModel(
          _CountingAccountRepository(failure: caso.key),
          connectivity,
          session,
        );
        await failing.submit('demo1234', 'Nueva1234', 'Nueva1234');
        expect(failing.error, caso.value, reason: '${caso.key}');
        expect(session.status, SessionStatus.authenticated);
      }
    });
  });

  group('Olvidé mi contraseña', () {
    test('pide el usuario', () async {
      final vm = ForgotPasswordViewModel(
        MockAccountRepository(delay: Duration.zero),
        connectivity,
      );
      await vm.submit('   ');
      expect(vm.error, ForgotPasswordError.emptyUsername);
    });

    test('envía el aviso y confirma sin revelar si el usuario existe', () async {
      final repository = MockAccountRepository(delay: Duration.zero);
      final vm = ForgotPasswordViewModel(repository, connectivity);
      await vm.submit('usuario.que.no.existe');
      expect(vm.status, ForgotPasswordStatus.sent);
      expect(repository.resetRequests, ['usuario.que.no.existe']);
    });

    test('sin internet no envía nada', () async {
      connectivity.online = false;
      final repository = MockAccountRepository(delay: Duration.zero);
      final vm = ForgotPasswordViewModel(repository, connectivity);
      await vm.submit('ana');
      expect(vm.error, ForgotPasswordError.noConnection);
      expect(repository.resetRequests, isEmpty);
    });

    test('si el servicio falla, lo avisa y permite reintentar', () async {
      final vm = ForgotPasswordViewModel(
        _CountingAccountRepository(failure: AccountFailureType.server),
        connectivity,
      );
      await vm.submit('ana');
      expect(vm.error, ForgotPasswordError.serviceUnavailable);
      expect(vm.canSubmit, isTrue);
    });
  });

  group('Solicitar una cuenta', () {
    late MockAccountRepository repository;
    late RequestAccountViewModel vm;

    setUp(() {
      repository = MockAccountRepository(delay: Duration.zero);
      vm = RequestAccountViewModel(repository, connectivity);
    });

    test('valida el nombre, el correo y la sucursal', () async {
      await vm.submit('', 'correo-sin-arroba', null);
      expect(vm.error, RequestAccountError.invalidData);
      expect(vm.nameMissing, isTrue);
      expect(vm.emailInvalid, isTrue);
      expect(vm.branchMissing, isTrue);
      expect(repository.accountRequests, isEmpty);
    });

    test('rechaza una sucursal que no existe', () async {
      await vm.submit('Rosa Díaz', 'rosa@correo.com', 'Sucursal inventada');
      expect(vm.branchMissing, isTrue);
    });

    test('envía la solicitud sin crear ninguna cuenta', () async {
      await vm.submit('Rosa Díaz', 'rosa@correo.com', 'Zacatlán');
      expect(vm.status, RequestAccountStatus.sent);
      expect(repository.accountRequests, ['rosa@correo.com']);
    });

    test('sin internet no envía nada', () async {
      connectivity.online = false;
      await vm.submit('Rosa Díaz', 'rosa@correo.com', 'Zacatlán');
      expect(vm.error, RequestAccountError.noConnection);
      expect(repository.accountRequests, isEmpty);
    });
  });

  group('Contraseña temporal', () {
    test('el usuario de ejemplo temporal debe cambiar la contraseña', () async {
      final auth = MockAuthRepository(
        InMemoryTokenStorage(),
        delay: Duration.zero,
      );
      final session = await auth.login(
        MockAuthRepository.temporaryUsername,
        MockAuthRepository.demoPassword,
      );
      expect(session.user.mustChangePassword, isTrue);
    });

    test('un usuario normal no debe cambiarla', () async {
      final auth = MockAuthRepository(
        InMemoryTokenStorage(),
        delay: Duration.zero,
      );
      final session = await auth.login(
        MockAuthRepository.sellerUsername,
        MockAuthRepository.demoPassword,
      );
      expect(session.user.mustChangePassword, isFalse);
    });

    test('la marca se conserva al guardar y leer el usuario', () {
      final user = User.fromJson({
        'id': 'u1',
        'name': 'Rosa',
        'role': 'ROLE_VENDEDOR',
        'branch': {'id': 'b1', 'name': 'Zacatlán'},
        'mustChangePassword': true,
      });
      expect(user.mustChangePassword, isTrue);
      expect(User.fromJson(user.toJson()).mustChangePassword, isTrue);
    });
  });
}
