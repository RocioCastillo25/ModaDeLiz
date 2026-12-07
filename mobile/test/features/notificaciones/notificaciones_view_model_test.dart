import 'dart:async';

import 'package:checklizz/data/models/app_notification.dart';
import 'package:checklizz/data/models/transfer.dart';
import 'package:checklizz/data/repositories/mock_transfer_repositories.dart';
import 'package:checklizz/data/repositories/notificacion_repository.dart';
import 'package:checklizz/data/repositories/transfer_failure.dart';
import 'package:checklizz/features/notificaciones/notificaciones_view_model.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repositorio que cuenta las consultas y puede fallar.
class _RecordingNotificaciones implements NotificacionRepository {
  _RecordingNotificaciones(this._inner);

  final NotificacionRepository _inner;
  int summaryCalls = 0;
  int listCalls = 0;
  int markReadCalls = 0;
  TransferFailureType? summaryFailure;
  TransferFailureType? listFailure;
  TransferFailureType? markFailure;
  Completer<int>? summaryResponse;
  Completer<List<AppNotification>>? listResponse;

  @override
  Future<int> unreadCount() {
    summaryCalls++;
    if (summaryFailure != null) throw TransferFailure(summaryFailure!);
    final response = summaryResponse;
    if (response != null) return response.future;
    return _inner.unreadCount();
  }

  @override
  Future<List<AppNotification>> list() {
    listCalls++;
    if (listFailure != null) throw TransferFailure(listFailure!);
    final response = listResponse;
    if (response != null) return response.future;
    return _inner.list();
  }

  @override
  Future<AppNotification> markRead(int id) async {
    markReadCalls++;
    if (markFailure != null) throw TransferFailure(markFailure!);
    return _inner.markRead(id);
  }

  @override
  Future<int> markAllRead() => _inner.markAllRead();
}

void main() {
  late MockTransferStore store;
  late _RecordingNotificaciones repo;
  late NotificacionesViewModel vm;

  setUp(() {
    store = MockTransferStore(delay: Duration.zero);
    repo = _RecordingNotificaciones(MockNotificacionRepository(store));
    vm = NotificacionesViewModel(repo, interval: const Duration(seconds: 30));
  });

  tearDown(() => vm.dispose());

  group('Indicador de avisos sin leer', () {
    test('al iniciar consulta el resumen y muestra cuántos hay sin leer', () async {
      expect(vm.unread, isNull, reason: 'aún no se sabe');
      await vm.start();
      expect(vm.unread, 3);
      expect(repo.summaryCalls, 1);
    });

    test('se actualiza solo cada 30 segundos mientras la app está en primer plano', () {
      fakeAsync((async) {
        vm.start();
        async.elapse(const Duration(milliseconds: 5));
        expect(vm.unread, 3);

        store.arrive(1, NotificationType.approved, 'Nuevo aviso');
        async.elapse(const Duration(seconds: 31));
        async.elapse(const Duration(milliseconds: 5));
        expect(vm.unread, 4, reason: 'el aviso nuevo sube el contador');
        expect(repo.summaryCalls, 2);

        async.elapse(const Duration(seconds: 30));
        async.elapse(const Duration(milliseconds: 5));
        expect(repo.summaryCalls, 3);
      });
    });

    test('en segundo plano no consulta y al volver consulta de inmediato', () {
      fakeAsync((async) {
        vm.start();
        async.elapse(const Duration(milliseconds: 5));
        vm.pause();
        final before = repo.summaryCalls;
        async.elapse(const Duration(minutes: 5));
        async.elapse(const Duration(milliseconds: 5));
        expect(repo.summaryCalls, before, reason: 'no consulta en segundo plano');

        store.arrive(2, NotificationType.rejected, 'Otro aviso');
        vm.resume();
        async.elapse(const Duration(milliseconds: 5));
        expect(repo.summaryCalls, before + 1);
        expect(vm.unread, 4);
      });
    });

    test('un fallo de la consulta conserva el último valor y no inventa números', () async {
      await vm.start();
      expect(vm.unread, 3);
      repo.summaryFailure = TransferFailureType.network;
      await vm.refreshSummary();
      expect(vm.unread, 3, reason: 'conserva el último valor válido');
    });

    test('si nunca hubo un valor válido, el indicador queda sin dato', () async {
      repo.summaryFailure = TransferFailureType.server;
      await vm.start();
      expect(vm.unread, isNull);
      expect(vm.badgeCount, 0, reason: 'no muestra ningún número');
    });

    test('ignora un resumen tardío después de cerrar sesión', () async {
      final response = Completer<int>();
      repo.summaryResponse = response;
      var notifications = 0;
      vm.addListener(() => notifications++);

      final pending = vm.refreshSummary();
      vm.reset();
      final notificationsAfterReset = notifications;
      response.complete(42);
      await pending;

      expect(vm.unread, isNull);
      expect(notifications, notificationsAfterReset,
          reason: 'la respuesta obsoleta no repone el contador');
    });

    test('con cero avisos no se muestra número', () async {
      await vm.start();
      await vm.markAllRead();
      expect(vm.unread, 0);
      expect(vm.badgeCount, 0);
    });

    test('al detenerse deja de consultar', () {
      fakeAsync((async) {
        vm.start();
        async.elapse(const Duration(milliseconds: 5));
        vm.stop();
        final before = repo.summaryCalls;
        async.elapse(const Duration(minutes: 2));
        expect(repo.summaryCalls, before);
      });
    });

    test('reanudar sin haber iniciado no consulta', () {
      fakeAsync((async) {
        vm.resume();
        async.elapse(const Duration(minutes: 2));
        expect(repo.summaryCalls, 0);
      });
    });
  });

  group('Centro de avisos', () {
    test('carga la lista, los más recientes primero', () async {
      final future = vm.loadList();
      expect(vm.status, NotificacionesStatus.loading);
      await future;
      expect(vm.status, NotificacionesStatus.data);
      expect(vm.items.first.id, 5);
      expect(vm.items.where((n) => !n.read), hasLength(3));
    });

    test('sin avisos muestra el estado vacío', () async {
      final empty = _RecordingNotificaciones(MockNotificacionRepository(store));
      store.markAllRead();
      // Se vacía la lista del almacén con un repositorio vacío.
      final emptyRepo = _EmptyNotificaciones();
      final emptyVm = NotificacionesViewModel(emptyRepo);
      addTearDown(emptyVm.dispose);
      await emptyVm.loadList();
      expect(emptyVm.status, NotificacionesStatus.empty);
      expect(empty.listCalls, 0);
    });

    test('un fallo muestra un mensaje claro y permite reintentar', () async {
      repo.listFailure = TransferFailureType.network;
      await vm.loadList();
      expect(vm.status, NotificacionesStatus.error);
      expect(vm.errorMessage, contains('conexión'));

      repo.listFailure = null;
      await vm.loadList();
      expect(vm.status, NotificacionesStatus.data);
    });

    test('ignora una lista tardía después de cerrar sesión', () async {
      final staleList = await MockNotificacionRepository(store).list();
      final response = Completer<List<AppNotification>>();
      repo.listResponse = response;
      var notifications = 0;
      vm.addListener(() => notifications++);

      final pending = vm.loadList();
      vm.reset();
      final notificationsAfterReset = notifications;
      response.complete(staleList);
      await pending;

      expect(vm.items, isEmpty);
      expect(vm.status, NotificacionesStatus.idle);
      expect(vm.errorMessage, isNull);
      expect(notifications, notificationsAfterReset,
          reason: 'la respuesta obsoleta no cambia ni notifica el estado');
    });

    test('un mismo aviso nunca aparece dos veces aunque se consulte varias veces', () async {
      await vm.loadList();
      await vm.loadList();
      await vm.loadList();
      final ids = vm.items.map((n) => n.id).toList();
      expect(ids.toSet().length, ids.length, reason: 'sin avisos duplicados');
    });

    test('un cambio de estado hecho en la web genera un solo aviso', () async {
      await vm.loadList();
      final before = vm.items.length;
      store.changeStatus(1, TransferStatus.approved);
      await vm.loadList();
      await vm.loadList();
      expect(vm.items.length, before + 1);
    });
  });

  group('Abrir un aviso', () {
    test('lo marca como leído, baja el indicador y devuelve su traspaso', () async {
      await vm.start();
      await vm.loadList();
      final target = vm.items.firstWhere((n) => !n.read);
      final transferId = await vm.open(target);

      expect(transferId, target.transferId);
      expect(vm.items.firstWhere((n) => n.id == target.id).read, isTrue);
      expect(vm.unread, 2);
    });

    test('un aviso ya leído no baja el indicador', () async {
      await vm.start();
      await vm.loadList();
      final read = vm.items.firstWhere((n) => n.read);
      await vm.open(read);
      expect(vm.unread, 3);
      expect(repo.markReadCalls, 0, reason: 'no hace falta volver a marcarlo');
    });

    test('un aviso sin traspaso solo queda leído', () async {
      final orphan = store.arrive(0, NotificationType.unknown, 'Aviso general');
      await vm.loadList();
      final noTransfer = AppNotification(
        id: orphan.id,
        type: orphan.type,
        message: orphan.message,
        read: false,
        createdAt: orphan.createdAt,
      );
      final id = await vm.open(noTransfer);
      expect(id, isNull);
    });

    test('si falla al marcarlo, igual abre el traspaso y deja el aviso sin leer', () async {
      await vm.start();
      await vm.loadList();
      repo.markFailure = TransferFailureType.network;
      final target = vm.items.firstWhere((n) => !n.read);
      final transferId = await vm.open(target);

      expect(transferId, target.transferId);
      expect(vm.items.firstWhere((n) => n.id == target.id).read, isFalse);
      expect(vm.unread, 3, reason: 'se revierte el cambio local');
    });
  });

  group('Marcar todo como leído', () {
    test('deja todos los avisos leídos y el indicador en cero', () async {
      await vm.start();
      await vm.loadList();
      await vm.markAllRead();
      expect(vm.items.every((n) => n.read), isTrue);
      expect(vm.unread, 0);
    });
  });

  test('al cerrar sesión se limpia el estado y se detiene la consulta', () {
    fakeAsync((async) {
      vm.start();
      async.elapse(const Duration(milliseconds: 5));
      vm.reset();
      expect(vm.unread, isNull);
      expect(vm.items, isEmpty);
      final before = repo.summaryCalls;
      async.elapse(const Duration(minutes: 2));
      expect(repo.summaryCalls, before);
    });
  });
}

class _EmptyNotificaciones implements NotificacionRepository {
  @override
  Future<int> unreadCount() async => 0;

  @override
  Future<List<AppNotification>> list() async => const [];

  @override
  Future<AppNotification> markRead(int id) => throw UnimplementedError();

  @override
  Future<int> markAllRead() async => 0;
}
