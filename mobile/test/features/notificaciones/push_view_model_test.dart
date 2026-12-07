import 'package:checklizz/data/repositories/push_registration_repository.dart';
import 'package:checklizz/data/services/push_service.dart';
import 'package:checklizz/features/notificaciones/push_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_push_service.dart';

void main() {
  late FakePushService service;
  late MockPushRegistrationRepository registration;
  late InMemoryPushPromptStore store;
  late PushViewModel vm;

  PushViewModel build() => PushViewModel(service, registration, store);

  setUp(() {
    service = FakePushService();
    registration = MockPushRegistrationRepository();
    store = InMemoryPushPromptStore();
    vm = build();
  });

  tearDown(() => vm.dispose());

  group('Explicación y permiso', () {
    test('la primera vez pide explicar y no pide el permiso todavía', () async {
      await vm.start();
      expect(vm.status, PushStatus.needsExplanation);
      expect(service.permissionRequests, 0,
          reason: 'el permiso solo se pide después de explicar');
      expect(registration.tokens, isEmpty);
    });

    test('al aceptar pide el permiso, obtiene el token y lo registra', () async {
      await vm.start();
      await vm.accept();
      expect(vm.status, PushStatus.active);
      expect(service.permissionRequests, 1);
      expect(registration.tokens, {'token-de-prueba'});
    });

    test('con el permiso negado no registra nada y queda solo con avisos dentro de la app', () async {
      service.permission = PushPermission.denied;
      await vm.start();
      await vm.accept();
      expect(vm.status, PushStatus.declined);
      expect(registration.tokens, isEmpty);
    });

    test('si la persona dice "Ahora no" no se pide el permiso ni se vuelve a preguntar', () async {
      await vm.start();
      await vm.decline();
      expect(vm.status, PushStatus.declined);
      expect(service.permissionRequests, 0);

      final second = build();
      addTearDown(second.dispose);
      await second.start();
      expect(second.status, PushStatus.declined,
          reason: 'no se vuelve a preguntar tras decidir');
      expect(service.permissionRequests, 0,
          reason: 'quien dijo "Ahora no" no recibe el diálogo del sistema');
    });

    test('una vez decidido, los siguientes inicios de sesión registran en silencio', () async {
      await vm.start();
      await vm.accept();
      registration.tokens.clear();

      final second = build();
      addTearDown(second.dispose);
      await second.start();
      expect(second.status, PushStatus.active);
      expect(registration.tokens, {'token-de-prueba'});
    });

    test('sin servicio de mensajería no muestra nada ni pide nada', () async {
      final noop = PushViewModel(
        const NoopPushService(),
        registration,
        store,
      );
      addTearDown(noop.dispose);
      await noop.start();
      expect(noop.status, PushStatus.idle);
      expect(registration.tokens, isEmpty);
    });

    test('sin token disponible queda sin push y sin error', () async {
      service.token = null;
      await vm.start();
      await vm.accept();
      expect(vm.status, PushStatus.declined);
      expect(registration.tokens, isEmpty);
    });
  });

  group('Registro en el servidor', () {
    test('un servidor sin soporte (false) no muestra error y la app sigue', () async {
      registration.supported = false;
      await vm.start();
      await vm.accept();
      expect(vm.status, PushStatus.active,
          reason: 'el push es un extra; no hay error visible');
      expect(registration.tokens, isEmpty);
    });

    test('al cerrar sesión da de baja el token y limpia el estado', () async {
      await vm.start();
      await vm.accept();
      expect(registration.tokens, isNotEmpty);

      await vm.unregister();
      expect(registration.tokens, isEmpty);
      expect(vm.status, PushStatus.idle);
    });

    test('cerrar sesión sin haber registrado nada no falla', () async {
      await vm.start();
      await vm.unregister();
      expect(vm.status, PushStatus.idle);
    });
  });

  group('Tocar una notificación', () {
    test('emite el traspaso para abrir su detalle', () async {
      await vm.start();
      final opened = <int>[];
      vm.transferOpened.listen(opened.add);

      service.tapNotification(7);
      await Future<void>.delayed(Duration.zero);
      expect(opened, [7]);
    });

    test('al cerrar sesión deja de escuchar las notificaciones', () async {
      await vm.start();
      final opened = <int>[];
      vm.transferOpened.listen(opened.add);
      await vm.unregister();

      service.tapNotification(9);
      await Future<void>.delayed(Duration.zero);
      expect(opened, isEmpty);
    });
  });
}
