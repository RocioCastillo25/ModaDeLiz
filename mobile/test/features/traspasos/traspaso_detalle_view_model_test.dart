import 'package:checklizz/core/security/in_memory_token_storage.dart';
import 'package:checklizz/data/models/transfer.dart';
import 'package:checklizz/data/repositories/mock_auth_repository.dart';
import 'package:checklizz/data/repositories/mock_transfer_repositories.dart';
import 'package:checklizz/data/repositories/transfer_failure.dart';
import 'package:checklizz/data/repositories/traspaso_repository.dart';
import 'package:checklizz/features/traspasos/traspaso_detalle_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _FlakyTraspasos implements TraspasoRepository {
  _FlakyTraspasos(this._inner);

  final TraspasoRepository _inner;
  TransferFailureType? failure;
  int calls = 0;

  @override
  Future<Transfer> getById(int id) async {
    calls++;
    if (failure != null) throw TransferFailure(failure!);
    return _inner.getById(id);
  }

  @override
  Future<List<Transfer>> list({TransferStatus? status}) => _inner.list(status: status);

  @override
  Future<Transfer> request(TransferRequest request) => _inner.request(request);
}

void main() {
  late MockTransferStore store;
  late _FlakyTraspasos traspasos;

  setUp(() async {
    store = MockTransferStore(delay: Duration.zero);
    final user = (await MockAuthRepository(InMemoryTokenStorage(), delay: Duration.zero)
            .login('demo.vendedor', MockAuthRepository.demoPassword))
        .user;
    traspasos = _FlakyTraspasos(MockTraspasoRepository(store, () => user));
  });

  test('carga el detalle con sus líneas y su estado', () async {
    final vm = TraspasoDetalleViewModel(traspasos, id: 2);
    final future = vm.load();
    expect(vm.status, DetalleStatus.loading);
    await future;
    expect(vm.status, DetalleStatus.data);
    expect(vm.transfer?.status, TransferStatus.approved);
    expect(vm.transfer?.lines, hasLength(2));
    expect(vm.transfer?.approverName, isNotNull);
  });

  test('una solicitud sin aprobar no muestra aprobador', () async {
    final vm = TraspasoDetalleViewModel(traspasos, id: 1);
    await vm.load();
    expect(vm.transfer?.approverName, isNull);
  });

  test('un traspaso que no existe o no es suyo muestra "no encontrado"', () async {
    final vm = TraspasoDetalleViewModel(traspasos, id: 6); // es de otro usuario
    await vm.load();
    expect(vm.status, DetalleStatus.error);
    expect(vm.errorMessage, 'No encontramos ese traspaso.');
  });

  test('un fallo de red permite reintentar', () async {
    final vm = TraspasoDetalleViewModel(traspasos, id: 1);
    traspasos.failure = TransferFailureType.network;
    await vm.load();
    expect(vm.status, DetalleStatus.error);
    expect(vm.errorMessage, contains('conexión'));

    traspasos.failure = null;
    await vm.refresh();
    expect(vm.status, DetalleStatus.data);
  });

  test('actualizar refleja el estado vigente', () async {
    final vm = TraspasoDetalleViewModel(traspasos, id: 1);
    await vm.load();
    expect(vm.transfer?.status, TransferStatus.requested);
    store.changeStatus(1, TransferStatus.inTransit);
    await vm.refresh();
    expect(vm.transfer?.status, TransferStatus.inTransit);
  });

  test('con datos de la lista los muestra de inmediato y luego los actualiza', () async {
    final initial = await traspasos.getById(1);
    traspasos.calls = 0;
    final vm = TraspasoDetalleViewModel(traspasos, id: 1, initial: initial);
    expect(vm.status, DetalleStatus.data);
    expect(vm.transfer?.id, 1);
    store.changeStatus(1, TransferStatus.approved);
    await vm.load();
    expect(traspasos.calls, 1);
    expect(vm.transfer?.status, TransferStatus.approved);
  });

  test('si falla al actualizar conserva lo que ya mostraba y avisa', () async {
    final initial = await traspasos.getById(1);
    final vm = TraspasoDetalleViewModel(traspasos, id: 1, initial: initial);
    traspasos.failure = TransferFailureType.network;
    await vm.load();
    expect(vm.transfer, isNotNull);
    expect(vm.refreshError, contains('conexión'));
    expect(vm.status, DetalleStatus.data);
  });

  test('el detalle no ofrece ninguna acción sobre el estado', () async {
    final vm = TraspasoDetalleViewModel(traspasos, id: 1);
    await vm.load();
    // Solo lectura: el contrato del ViewModel no tiene acciones de estado.
    expect(vm.canChangeStatus, isFalse);
  });

  test('al cerrar sesión se limpia el estado', () async {
    final vm = TraspasoDetalleViewModel(traspasos, id: 1);
    await vm.load();
    vm.reset();
    expect(vm.transfer, isNull);
  });
}
