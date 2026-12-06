import 'dart:async';

import 'package:checklizz/core/security/in_memory_token_storage.dart';
import 'package:checklizz/data/models/prenda_ficha.dart';
import 'package:checklizz/data/models/stock_item.dart';
import 'package:checklizz/data/models/transfer.dart';
import 'package:checklizz/data/repositories/mock_auth_repository.dart';
import 'package:checklizz/data/repositories/mock_catalog_repositories.dart';
import 'package:checklizz/data/repositories/mock_transfer_repositories.dart';
import 'package:checklizz/data/repositories/transfer_failure.dart';
import 'package:checklizz/data/repositories/traspaso_repository.dart';
import 'package:checklizz/data/services/connectivity_service.dart';
import 'package:checklizz/features/traspasos/solicitud_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _Connectivity implements ConnectivityService {
  bool online = true;

  @override
  Future<bool> isOnline() async => online;
}

/// Repositorio que cuenta los envíos y puede fallar o esperar.
class _RecordingTraspasos implements TraspasoRepository {
  _RecordingTraspasos(this._inner);

  final TraspasoRepository _inner;
  final List<TransferRequest> sent = [];
  TransferFailureType? failure;
  Completer<void>? gate;

  @override
  Future<Transfer> request(TransferRequest request) async {
    sent.add(request);
    if (gate != null) await gate!.future;
    if (failure != null) throw TransferFailure(failure!);
    return _inner.request(request);
  }

  @override
  Future<List<Transfer>> list({TransferStatus? status}) => _inner.list(status: status);

  @override
  Future<Transfer> getById(int id) => _inner.getById(id);
}

void main() {
  late MockCatalogStore catalog;
  late MockTransferStore store;
  late _RecordingTraspasos traspasos;
  late _Connectivity connectivity;
  late PrendaFicha ficha;
  late SolicitudViewModel vm;

  const huau = 'branch-huauchinango';
  const chig = 'branch-chignahuapan';

  StockItem comboOf(String branch, String size, String color) => vm.availableCombos
      .firstWhere((s) => s.branchId == branch && s.size == size && s.color == color);

  setUp(() async {
    catalog = MockCatalogStore(delay: Duration.zero);
    final user = await MockAuthRepository(InMemoryTokenStorage(), delay: Duration.zero)
        .login('demo.vendedor', MockAuthRepository.demoPassword)
        .then((s) => s.user);
    store = MockTransferStore(delay: Duration.zero, catalog: catalog);
    traspasos = _RecordingTraspasos(MockTraspasoRepository(store, () => user));
    connectivity = _Connectivity();
    ficha = await MockPrendaRepository(catalog).getById(1);
    vm = SolicitudViewModel(
      traspasos,
      MockPrendaRepository(catalog),
      connectivity,
      ficha: ficha,
      ownBranchId: 'branch-zacatlan',
    );
  });

  tearDown(() => vm.dispose());

  group('Origen', () {
    test('solo ofrece sucursales con piezas y nunca la propia', () {
      final ids = vm.origins.map((b) => b.id).toList();
      expect(ids, containsAll([huau, chig, 'branch-xicotepec']));
      expect(ids, isNot(contains('branch-zacatlan')));
      expect(ids, isNot(contains('branch-ahuazotepec')), reason: 'allí está agotada');
    });

    test('sin origen todavía no hay combinaciones para agregar', () {
      expect(vm.origin, isNull);
      expect(vm.availableCombos, isEmpty);
      expect(vm.canContinue, isFalse);
    });

    test('con un origen, solo ofrece sus existencias con piezas', () {
      vm.selectOrigin(huau);
      expect(vm.availableCombos.map((s) => '${s.size} ${s.color}'), ['M Rosa', 'G Rosa']);
    });

    test('un origen desconocido o la sucursal propia no se aceptan', () {
      vm.selectOrigin('branch-zacatlan');
      expect(vm.origin, isNull);
      vm.selectOrigin('branch-otra');
      expect(vm.origin, isNull);
    });
  });

  group('Líneas', () {
    setUp(() => vm.selectOrigin(huau));

    test('agrega líneas con las existencias del origen', () {
      vm.addLine(comboOf(huau, 'M', 'Rosa'));
      vm.addLine(comboOf(huau, 'G', 'Rosa'));
      expect(vm.lines, hasLength(2));
      expect(vm.availableCombos, isEmpty, reason: 'ya no quedan combinaciones');
    });

    test('no repite la misma talla y color: avisa que ya está', () {
      final combo = comboOf(huau, 'M', 'Rosa');
      vm.addLine(combo);
      vm.addLine(combo);
      expect(vm.lines, hasLength(1));
      expect(vm.notice, 'Esa talla y color ya está en la lista.');
    });

    test('quitar una línea la devuelve a las opciones', () {
      vm.addLine(comboOf(huau, 'M', 'Rosa'));
      vm.removeLine(0);
      expect(vm.lines, isEmpty);
      expect(vm.availableCombos, hasLength(2));
    });

    test('sin líneas no se puede continuar', () {
      expect(vm.canContinue, isFalse);
      vm.confirm();
      expect(vm.status, SolicitudStatus.editing);
    });

    for (final entry in {
      '': 'Escribe la cantidad.',
      '0': 'La cantidad debe ser mayor que cero.',
      '-1': 'La cantidad debe ser mayor que cero.',
      '1.5': 'Escribe un número entero.',
      'abc': 'Escribe un número entero.',
    }.entries) {
      test('la cantidad "${entry.key}" no se puede enviar y se indica la línea', () {
        vm.addLine(comboOf(huau, 'M', 'Rosa'));
        vm.setQuantity(0, entry.key);
        expect(vm.lineError(0), entry.value);
        expect(vm.canContinue, isFalse);
        vm.confirm();
        expect(vm.status, SolicitudStatus.editing);
      });
    }

    test('una sola línea inválida impide continuar aunque las demás estén bien', () {
      vm.addLine(comboOf(huau, 'M', 'Rosa'));
      vm.addLine(comboOf(huau, 'G', 'Rosa'));
      vm.setQuantity(0, '2');
      vm.setQuantity(1, '0');
      expect(vm.canContinue, isFalse);
      vm.setQuantity(1, '1');
      expect(vm.canContinue, isTrue);
    });

    test('pedir más de lo que se ve avisa, pero no bloquea', () {
      vm.addLine(comboOf(huau, 'M', 'Rosa')); // 8 piezas
      vm.setQuantity(0, '99');
      expect(vm.lineWarning(0), 'Solo hay 8 piezas.');
      expect(vm.canContinue, isTrue);
    });

    test('acepta como máximo 50 líneas', () {
      expect(TransferRequest.maxLines, 50);
      // El origen de ejemplo solo tiene 2 combinaciones; se comprueba la regla.
      expect(vm.canAddMore, isTrue);
      vm.addLine(comboOf(huau, 'M', 'Rosa'));
      vm.addLine(comboOf(huau, 'G', 'Rosa'));
      expect(vm.canAddMore, isFalse, reason: 'no quedan combinaciones');
    });

    test('cambiar de origen con líneas pide confirmación y las vacía', () {
      vm.addLine(comboOf(huau, 'M', 'Rosa'));
      final applied = vm.selectOrigin(chig);
      expect(applied, isFalse);
      expect(vm.pendingOrigin, chig);
      expect(vm.origin, huau, reason: 'todavía no cambia');

      vm.confirmOriginChange();
      expect(vm.origin, chig);
      expect(vm.lines, isEmpty);
      expect(vm.pendingOrigin, isNull);
    });

    test('se puede cancelar el cambio de origen', () {
      vm.addLine(comboOf(huau, 'M', 'Rosa'));
      vm.selectOrigin(chig);
      vm.cancelOriginChange();
      expect(vm.origin, huau);
      expect(vm.lines, hasLength(1));
    });

    test('cambiar de origen sin líneas es inmediato', () {
      expect(vm.selectOrigin(chig), isTrue);
      expect(vm.origin, chig);
    });
  });

  group('Confirmación y envío', () {
    setUp(() {
      vm.selectOrigin(huau);
      vm.addLine(comboOf(huau, 'M', 'Rosa'));
      vm.addLine(comboOf(huau, 'G', 'Rosa'));
      vm.setQuantity(0, '2');
      vm.setQuantity(1, '1');
    });

    test('pide confirmar con todas las líneas, el origen y el destino', () {
      vm.confirm();
      expect(vm.status, SolicitudStatus.confirming);
      expect(vm.summaryLines, ['Talla M · Rosa · 2 piezas', 'Talla G · Rosa · 1 pieza']);
      expect(vm.originName, 'Huauchinango');
    });

    test('se puede volver a editar desde la confirmación', () {
      vm.confirm();
      vm.backToEditing();
      expect(vm.status, SolicitudStatus.editing);
      expect(traspasos.sent, isEmpty);
    });

    test('una solicitud aceptada queda en estado solicitado', () async {
      vm.confirm();
      await vm.submit();
      expect(vm.status, SolicitudStatus.done);
      expect(vm.result?.status, TransferStatus.requested);
      expect(vm.result?.lines, hasLength(2));
      expect(vm.result?.destinationBranchName, 'Zacatlán');
    });

    test('envía el origen y las líneas de la misma prenda', () async {
      vm.confirm();
      await vm.submit();
      final sent = traspasos.sent.single;
      expect(sent.originBranchId, huau);
      expect(sent.lines.map((l) => (l.prendaId, l.size, l.color, l.quantity)), [
        (1, 'M', 'Rosa', 2),
        (1, 'G', 'Rosa', 1),
      ]);
    });

    test('un doble toque crea una sola solicitud', () async {
      traspasos.gate = Completer<void>();
      vm.confirm();
      final first = vm.submit();
      expect(vm.status, SolicitudStatus.submitting);
      expect(vm.canSubmit, isFalse);
      final second = vm.submit();
      traspasos.gate!.complete();
      await Future.wait([first, second]);
      expect(traspasos.sent, hasLength(1));
    });

    test('sin conexión avisa y no intenta el envío', () async {
      connectivity.online = false;
      vm.confirm();
      await vm.submit();
      expect(vm.status, SolicitudStatus.error);
      expect(vm.errorMessage, contains('conexión'));
      expect(traspasos.sent, isEmpty);

      connectivity.online = true;
      await vm.submit();
      expect(vm.status, SolicitudStatus.done, reason: 'se puede reintentar');
    });

    test('un error del servicio no muestra detalles técnicos', () async {
      traspasos.failure = TransferFailureType.server;
      vm.confirm();
      await vm.submit();
      expect(vm.status, SolicitudStatus.error);
      expect(vm.errorMessage, isNot(contains('Exception')));
      expect(vm.canSubmit, isTrue);
    });

    test('si la conexión se pierde al enviar, avisa que no se sabe si se creó y no reenvía solo', () async {
      traspasos.failure = TransferFailureType.network;
      vm.confirm();
      await vm.submit();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(vm.status, SolicitudStatus.error);
      expect(vm.errorMessage, contains('No pudimos confirmar'));
      expect(vm.errorMessage, contains('Mis solicitudes'));
      expect(traspasos.sent.length, 1, reason: 'no hay reintentos automáticos');
    });

    test('un 403 avisa que no tiene permiso', () async {
      traspasos.failure = TransferFailureType.forbidden;
      vm.confirm();
      await vm.submit();
      expect(vm.errorMessage, 'No tienes permiso para esta acción.');
    });
  });

  group('Existencia insuficiente (409)', () {
    test('informa la existencia vigente y no crea nada', () async {
      vm.selectOrigin(huau);
      vm.addLine(comboOf(huau, 'M', 'Rosa'));
      vm.setQuantity(0, '99');
      vm.confirm();
      await vm.submit();

      expect(vm.status, SolicitudStatus.insufficient);
      expect(vm.errorMessage, contains('Talla M · Rosa'));
      expect(vm.errorMessage, contains('8'));
      expect(vm.result, isNull, reason: 'no se creó ninguna solicitud');
      expect(vm.latestFicha, isNotNull);
    });

    test('si otra persona vendió mientras tanto, usa lo vigente', () async {
      vm.selectOrigin(huau);
      vm.addLine(comboOf(huau, 'M', 'Rosa'));
      vm.setQuantity(0, '5');
      // Quedan 2 piezas en el origen.
      final item = catalog.stockOf(1).firstWhere(
        (s) => s.branchId == huau && s.size == 'M' && s.color == 'Rosa',
      );
      catalog.sell(item.id, 6);
      vm.confirm();
      await vm.submit();

      expect(vm.status, SolicitudStatus.insufficient);
      expect(vm.errorMessage, contains('2'));
      expect(vm.lineWarning(0), 'Solo hay 2 piezas.', reason: 'la línea se actualiza');
    });

    test('tras el aviso se puede corregir y enviar', () async {
      vm.selectOrigin(huau);
      vm.addLine(comboOf(huau, 'M', 'Rosa'));
      vm.setQuantity(0, '99');
      vm.confirm();
      await vm.submit();
      vm.backToEditing();
      vm.setQuantity(0, '3');
      vm.confirm();
      await vm.submit();
      expect(vm.status, SolicitudStatus.done);
    });
  });

  test('al cerrar sesión se limpia el estado', () {
    vm.selectOrigin(huau);
    vm.addLine(comboOf(huau, 'M', 'Rosa'));
    vm.reset();
    expect(vm.origin, isNull);
    expect(vm.lines, isEmpty);
    expect(vm.status, SolicitudStatus.editing);
  });
}
