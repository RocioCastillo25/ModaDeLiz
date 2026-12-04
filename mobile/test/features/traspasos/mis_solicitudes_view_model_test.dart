import 'dart:async';

import 'package:checklizz/core/security/in_memory_token_storage.dart';
import 'package:checklizz/data/models/transfer.dart';
import 'package:checklizz/data/models/user.dart';
import 'package:checklizz/data/repositories/mock_auth_repository.dart';
import 'package:checklizz/data/repositories/mock_transfer_repositories.dart';
import 'package:checklizz/data/repositories/transfer_failure.dart';
import 'package:checklizz/data/repositories/traspaso_repository.dart';
import 'package:checklizz/features/traspasos/mis_solicitudes_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _FlakyTraspasos implements TraspasoRepository {
  _FlakyTraspasos(this._inner);

  final TraspasoRepository _inner;
  TransferFailureType? failure;
  final List<TransferStatus?> filters = [];
  Completer<void>? gate;

  @override
  Future<List<Transfer>> list({TransferStatus? status}) async {
    filters.add(status);
    if (gate != null) await gate!.future;
    if (failure != null) throw TransferFailure(failure!);
    return _inner.list(status: status);
  }

  @override
  Future<Transfer> getById(int id) => _inner.getById(id);

  @override
  Future<Transfer> request(TransferRequest request) => _inner.request(request);
}

Future<User> _login(String username) async {
  final session = await MockAuthRepository(InMemoryTokenStorage(), delay: Duration.zero)
      .login(username, MockAuthRepository.demoPassword);
  return session.user;
}

void main() {
  late MockTransferStore store;
  late _FlakyTraspasos traspasos;

  Future<MisSolicitudesViewModel> build(String username, TransferListMode mode) async {
    final user = await _login(username);
    traspasos = _FlakyTraspasos(MockTraspasoRepository(store, () => user));
    return MisSolicitudesViewModel(traspasos, userId: user.id, mode: mode);
  }

  setUp(() => store = MockTransferStore(delay: Duration.zero));

  group('Mis solicitudes', () {
    test('muestra solo las solicitudes del usuario, las más recientes primero', () async {
      final vm = await build('demo.vendedor', TransferListMode.mine);
      final future = vm.load();
      expect(vm.status, MisSolicitudesStatus.loading);
      await future;

      expect(vm.status, MisSolicitudesStatus.data);
      expect(vm.items.map((t) => t.id), [1, 2, 3, 4, 5]);
      expect(vm.items.every((t) => t.requesterId == 'demo-1'), isTrue);
    });

    test('el gerente separa las suyas de las de su sucursal', () async {
      final mine = await build('demo.encargado', TransferListMode.mine);
      await mine.load();
      expect(mine.items.map((t) => t.id), [6]);

      final branch = await build('demo.encargado', TransferListMode.branch);
      await branch.load();
      expect(branch.items.map((t) => t.id).toSet(), {1, 3, 6, 7});
    });

    test('un empleado nunca ve solicitudes de otras personas', () async {
      final vm = await build('demo.vendedor', TransferListMode.branch);
      await vm.load();
      expect(vm.items.map((t) => t.id), isNot(contains(6)));
      expect(vm.items.map((t) => t.id), isNot(contains(8)));
    });

    test('el filtro por estado muestra solo ese estado y se puede quitar', () async {
      final vm = await build('demo.vendedor', TransferListMode.mine);
      await vm.load();
      await vm.setStatus(TransferStatus.approved);
      expect(vm.items.map((t) => t.status).toSet(), {TransferStatus.approved});
      expect(traspasos.filters.last, TransferStatus.approved);

      await vm.setStatus(null);
      expect(vm.items, hasLength(5));
      expect(vm.statusFilter, isNull);
    });

    test('un estado sin solicitudes deja el estado vacío', () async {
      final vm = await build('demo.encargado', TransferListMode.mine);
      await vm.load();
      await vm.setStatus(TransferStatus.received);
      expect(vm.status, MisSolicitudesStatus.empty);
    });

    test('sin solicitudes muestra el estado vacío', () async {
      store = MockTransferStore(delay: Duration.zero);
      final vm = await build('demo.encargado', TransferListMode.mine);
      await vm.load();
      await vm.setStatus(TransferStatus.rejected);
      expect(vm.status, MisSolicitudesStatus.empty);
      expect(vm.items, isEmpty);
    });

    test('un fallo de red muestra un mensaje claro y reintentar vuelve a cargar', () async {
      final vm = await build('demo.vendedor', TransferListMode.mine);
      traspasos.failure = TransferFailureType.network;
      await vm.load();
      expect(vm.status, MisSolicitudesStatus.error);
      expect(vm.errorMessage, contains('conexión'));

      traspasos.failure = null;
      await vm.retry();
      expect(vm.status, MisSolicitudesStatus.data);
      expect(vm.errorMessage, isNull);
    });

    test('un error del servicio no muestra detalles técnicos', () async {
      final vm = await build('demo.vendedor', TransferListMode.mine);
      traspasos.failure = TransferFailureType.server;
      await vm.load();
      expect(vm.errorMessage, isNot(contains('500')));
      expect(vm.errorMessage, isNot(contains('Exception')));
    });

    test('actualizar refleja los cambios de estado hechos en la web', () async {
      final vm = await build('demo.vendedor', TransferListMode.mine);
      await vm.load();
      expect(vm.items.firstWhere((t) => t.id == 1).status, TransferStatus.requested);
      store.changeStatus(1, TransferStatus.approved);
      await vm.refresh();
      expect(vm.items.firstWhere((t) => t.id == 1).status, TransferStatus.approved);
    });

    test('si falla al actualizar, conserva la lista que ya tenía y avisa', () async {
      final vm = await build('demo.vendedor', TransferListMode.mine);
      await vm.load();
      traspasos.failure = TransferFailureType.network;
      await vm.refresh();
      expect(vm.items, hasLength(5));
      expect(vm.refreshError, contains('conexión'));
      expect(vm.status, MisSolicitudesStatus.data);
    });

    test('una respuesta lenta no pisa a una más reciente', () async {
      final vm = await build('demo.vendedor', TransferListMode.mine);
      final firstGate = Completer<void>();
      traspasos.gate = firstGate;
      final slow = vm.load();
      traspasos.gate = null;
      await vm.setStatus(TransferStatus.received);
      expect(vm.items.map((t) => t.id), [4]);
      firstGate.complete();
      await slow;
      expect(vm.items.map((t) => t.id), [4]);
    });

    test('al cerrar sesión se limpia el estado', () async {
      final vm = await build('demo.vendedor', TransferListMode.mine);
      await vm.load();
      vm.reset();
      expect(vm.items, isEmpty);
      expect(vm.statusFilter, isNull);
    });
  });
}
