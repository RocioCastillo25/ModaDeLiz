import 'dart:convert';
import 'dart:typed_data';

import 'package:checklizz/core/network/api_client.dart';
import 'package:checklizz/core/network/auth_interceptor.dart';
import 'package:checklizz/data/repositories/push_registration_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.status, {this.offline = false});

  final int status;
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
      jsonEncode(<String, dynamic>{}),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

PairOfRepository _build(FakeAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.prueba/api/v1'))
    ..httpClientAdapter = adapter;
  final client = ApiClient(
    baseUrl: 'https://api.prueba/api/v1',
    dio: dio,
    interceptor: AuthInterceptor(readToken: () async => 'token', events: SessionEvents()),
  );
  return PairOfRepository(ApiPushRegistrationRepository(client), adapter);
}

class PairOfRepository {
  PairOfRepository(this.repository, this.adapter);
  final ApiPushRegistrationRepository repository;
  final FakeAdapter adapter;
}

void main() {
  test('registrar envía el token y la plataforma a POST /dispositivos', () async {
    final pair = _build(FakeAdapter(204));
    final ok = await pair.repository.register('abc');
    expect(ok, isTrue);
    expect(pair.adapter.last!.method, 'POST');
    expect(pair.adapter.last!.path, '/dispositivos');
    expect(pair.adapter.last!.data, {'token': 'abc', 'plataforma': 'android'});
  });

  test('un 404 (servidor sin soporte de push) devuelve false sin error', () async {
    final pair = _build(FakeAdapter(404));
    expect(await pair.repository.register('abc'), isFalse);
  });

  test('sin conexión registrar devuelve false sin error', () async {
    final pair = _build(FakeAdapter(200, offline: true));
    expect(await pair.repository.register('abc'), isFalse);
  });

  test('dar de baja llama a DELETE /dispositivos/{token} codificado', () async {
    final pair = _build(FakeAdapter(204));
    await pair.repository.unregister('a/b c');
    expect(pair.adapter.last!.method, 'DELETE');
    expect(pair.adapter.last!.path, contains('/dispositivos/a%2Fb%20c'));
  });

  test('dar de baja es idempotente: un 404 o un fallo de red no lanzan error', () async {
    await _build(FakeAdapter(404)).repository.unregister('abc');
    await _build(FakeAdapter(200, offline: true)).repository.unregister('abc');
  });

  test('la versión simulada guarda y quita tokens', () async {
    final mock = MockPushRegistrationRepository();
    expect(await mock.register('x'), isTrue);
    expect(mock.tokens, {'x'});
    await mock.unregister('x');
    expect(mock.tokens, isEmpty);
    mock.supported = false;
    expect(await mock.register('y'), isFalse);
  });
}
