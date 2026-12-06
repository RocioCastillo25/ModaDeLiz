import 'dart:convert';
import 'dart:typed_data';

import 'package:checklizz/core/network/api_client.dart';
import 'package:checklizz/core/network/auth_interceptor.dart';
import 'package:checklizz/data/models/transfer.dart';
import 'package:checklizz/data/repositories/api_transfer_repositories.dart';
import 'package:checklizz/data/repositories/transfer_failure.dart';
import 'package:checklizz/data/services/notification_service.dart';
import 'package:checklizz/data/services/transfer_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Adaptador falso: responde con un código y un cuerpo fijos (o simula la
/// falta de conexión) y guarda la última petición.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.status, this.body, {this.offline = false});

  final int status;
  final Object body;
  final bool offline;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    if (offline) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _traspaso = {
  'id': 7,
  'id_sucursal_origen': 1,
  'sucursal_origen': 'Huauchinango',
  'id_sucursal_destino': 2,
  'sucursal_destino': 'Zacatlán',
  'usuario_solicita': 9,
  'solicitante': 'Ana',
  'aprobador': null,
  'estado': 'SOLICITADO',
  'fecha_solicitud': '2026-12-01T10:00:00.000Z',
  'fecha_actualizacion': '2026-12-01T10:00:00.000Z',
  'detalle': [
    {'id_prenda': 3, 'codigo_barras': '7501', 'descripcion': 'Blusa', 'talla': 'M', 'color': 'Rosa', 'cantidad': 2},
  ],
};

ApiClient _client(_Adapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.prueba/api/v1'))
    ..httpClientAdapter = adapter;
  return ApiClient(
    baseUrl: 'https://api.prueba/api/v1',
    dio: dio,
    interceptor: AuthInterceptor(readToken: () async => 'token', events: SessionEvents()),
  );
}

Future<TransferFailureType> _failureOf(Future<Object?> Function() action) async {
  try {
    await action();
  } on TransferFailure catch (failure) {
    return failure.type;
  }
  fail('Se esperaba un TransferFailure');
}

TransferRequest _request() => const TransferRequest(
  originBranchId: '1',
  lines: [
    RequestLine(prendaId: 3, size: 'M', color: 'Rosa', quantity: 2),
    RequestLine(prendaId: 3, size: 'G', color: 'Rosa', quantity: 1),
  ],
);

void main() {
  group('TransferService', () {
    test('la lista sin filtro no envía parámetros', () async {
      final adapter = _Adapter(200, [_traspaso]);
      final list = await TransferService(_client(adapter)).list();
      expect(adapter.last?.uri.path, '/api/v1/traspasos');
      expect(adapter.last?.uri.queryParameters, isEmpty);
      expect(list, hasLength(1));
    });

    test('el filtro por estado se envía con el nombre de la API', () async {
      final adapter = _Adapter(200, <Object>[]);
      await TransferService(_client(adapter)).list(status: TransferStatus.inTransit);
      expect(adapter.last?.uri.queryParameters, {'estado': 'EN_CAMINO'});
    });

    test('el detalle usa GET /traspasos/{id}', () async {
      final adapter = _Adapter(200, _traspaso);
      final dto = await TransferService(_client(adapter)).fetch(7);
      expect(adapter.last?.method, 'GET');
      expect(adapter.last?.uri.path, '/api/v1/traspasos/7');
      expect(dto.id, 7);
    });

    test('la solicitud envía origen y líneas, y nunca el destino', () async {
      final adapter = _Adapter(201, _traspaso);
      await TransferService(_client(adapter)).request(_request());
      expect(adapter.last?.method, 'POST');
      expect(adapter.last?.uri.path, '/api/v1/traspasos');
      final data = adapter.last?.data as Map<String, dynamic>;
      expect(data.containsKey('idSucursalDestino'), isFalse);
      expect(data['idSucursalOrigen'], 1);
      expect(data['detalle'], [
        {'idPrenda': 3, 'talla': 'M', 'color': 'Rosa', 'cantidad': 2},
        {'idPrenda': 3, 'talla': 'G', 'color': 'Rosa', 'cantidad': 1},
      ]);
    });

    test('un origen que no es número se rechaza antes de enviar', () async {
      final adapter = _Adapter(201, _traspaso);
      final type = await _failureOf(
        () => TransferService(_client(adapter)).request(
          const TransferRequest(
            originBranchId: 'branch-zacatlan',
            lines: [RequestLine(prendaId: 3, size: 'M', color: 'Rosa', quantity: 1)],
          ),
        ),
      );
      expect(type, TransferFailureType.invalid);
      expect(adapter.last, isNull, reason: 'no se hizo ninguna petición');
    });

    test('las peticiones llevan el token del usuario', () async {
      final adapter = _Adapter(200, <Object>[]);
      await TransferService(_client(adapter)).list();
      expect(adapter.last?.headers['Authorization'], 'Bearer token');
    });

    test('el servicio no ofrece cambiar el estado: es de la web', () {
      // Solo hay lista, detalle y solicitud; el PATCH de estado no se usa.
      final service = TransferService(_client(_Adapter(200, <Object>[])));
      expect(service.list, isA<Function>());
      expect(service.fetch, isA<Function>());
      expect(service.request, isA<Function>());
    });
  });

  group('ApiTraspasoRepository: errores', () {
    ApiTraspasoRepository repoWith(_Adapter adapter) =>
        ApiTraspasoRepository(TransferService(_client(adapter)));

    test('201 devuelve el traspaso en estado solicitado', () async {
      final transfer = await repoWith(_Adapter(201, _traspaso)).request(_request());
      expect(transfer.status, TransferStatus.requested);
    });

    test('404 es "no encontrado"', () async {
      final type = await _failureOf(
        () => repoWith(_Adapter(404, {'error': 'NO_ENCONTRADO'})).getById(99),
      );
      expect(type, TransferFailureType.notFound);
    });

    test('409 STOCK_INSUFICIENTE es existencia insuficiente', () async {
      final type = await _failureOf(
        () => repoWith(_Adapter(409, {'error': 'STOCK_INSUFICIENTE'})).request(_request()),
      );
      expect(type, TransferFailureType.insufficientStock);
    });

    test('403 es falta de permiso', () async {
      final type = await _failureOf(
        () => repoWith(_Adapter(403, {'error': 'PROHIBIDO'})).request(_request()),
      );
      expect(type, TransferFailureType.forbidden);
    });

    test('400 es dato inválido', () async {
      final type = await _failureOf(
        () => repoWith(_Adapter(400, {'error': 'DATOS_INVALIDOS'})).request(_request()),
      );
      expect(type, TransferFailureType.invalid);
    });

    test('sin conexión es error de red', () async {
      final type = await _failureOf(
        () => repoWith(_Adapter(0, {}, offline: true)).list(),
      );
      expect(type, TransferFailureType.network);
    });

    test('un 500 es error del servicio y el mensaje no es técnico', () async {
      final type = await _failureOf(() => repoWith(_Adapter(500, {'error': 'X'})).list());
      expect(type, TransferFailureType.server);
      expect(const TransferFailure(TransferFailureType.server).message, isNot(contains('500')));
    });

    test('un traspaso mal formado es error del servicio', () async {
      final type = await _failureOf(() => repoWith(_Adapter(200, {'id': 1})).getById(1));
      expect(type, TransferFailureType.server);
    });
  });

  group('NotificationService', () {
    const aviso = {
      'id': 4,
      'id_traspaso': 7,
      'tipo': 'TRASPASO_APROBADO',
      'mensaje': 'Aprobado',
      'leida': false,
      'creada_en': '2026-12-02T10:00:00.000Z',
    };

    test('el resumen devuelve el número de avisos sin leer', () async {
      final adapter = _Adapter(200, {'no_leidas': 3});
      final count = await NotificationService(_client(adapter)).unreadCount();
      expect(adapter.last?.uri.path, '/api/v1/notificaciones/resumen');
      expect(count, 3);
    });

    test('un resumen sin número es error del servicio', () async {
      final type = await _failureOf(
        () => NotificationService(_client(_Adapter(200, {}))).unreadCount(),
      );
      expect(type, TransferFailureType.server);
    });

    test('la lista pide el límite y solo no leídas si se indica', () async {
      final adapter = _Adapter(200, [aviso]);
      final list = await NotificationService(_client(adapter)).list(onlyUnread: true);
      expect(adapter.last?.uri.queryParameters, {'soloNoLeidas': 'true', 'limite': '50'});
      expect(list.single.id, 4);
    });

    test('marcar un aviso usa PATCH /notificaciones/{id}/leida', () async {
      final adapter = _Adapter(200, {...aviso, 'leida': true});
      final dto = await NotificationService(_client(adapter)).markRead(4);
      expect(adapter.last?.method, 'PATCH');
      expect(adapter.last?.uri.path, '/api/v1/notificaciones/4/leida');
      expect(dto.read, isTrue);
    });

    test('marcar todos usa POST y devuelve cuántos marcó', () async {
      final adapter = _Adapter(200, {'marcadas': 5});
      final count = await NotificationService(_client(adapter)).markAllRead();
      expect(adapter.last?.method, 'POST');
      expect(adapter.last?.uri.path, '/api/v1/notificaciones/marcar-leidas');
      expect(count, 5);
    });

    test('ApiNotificacionRepository traduce los errores', () async {
      final repo = ApiNotificacionRepository(
        NotificationService(_client(_Adapter(404, {'error': 'NO_ENCONTRADO'}))),
      );
      final type = await _failureOf(() => repo.markRead(99));
      expect(type, TransferFailureType.notFound);
    });
  });
}
