import 'dart:typed_data';

import 'package:checklizz/core/network/api_client.dart';
import 'package:checklizz/core/network/api_exception.dart';
import 'package:checklizz/core/network/auth_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Adaptador que falla como lo haría la red: sin respuesta del servidor.
class _FailingAdapter implements HttpClientAdapter {
  _FailingAdapter(this.type);

  final DioExceptionType type;
  int attempts = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    attempts++;
    throw DioException(requestOptions: options, type: type);
  }

  @override
  void close({bool force = false}) {}
}

ApiClient _client(HttpClientAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://192.168.1.10:3000/api/v1'))
    ..httpClientAdapter = adapter;
  return ApiClient(
    baseUrl: 'http://192.168.1.10:3000/api/v1',
    dio: dio,
    interceptor: AuthInterceptor(
      readToken: () async => null,
      events: SessionEvents(),
    ),
  );
}

void main() {
  group('Tiempos de espera del cliente', () {
    for (final type in [
      DioExceptionType.connectionTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.connectionError,
    ]) {
      test('${type.name} se traduce a error de red sin detalles técnicos', () async {
        final adapter = _FailingAdapter(type);
        await expectLater(
          _client(adapter).post('/inventario/1/descuento', data: {'cantidad': 1}),
          throwsA(
            isA<ApiException>()
                .having((e) => e.kind, 'tipo', ApiErrorKind.network)
                .having((e) => e.statusCode, 'código', isNull),
          ),
        );
        expect(adapter.attempts, 1,
            reason: 'el cliente nunca repite solo una operación que modifica datos');
      });
    }
  });
}
