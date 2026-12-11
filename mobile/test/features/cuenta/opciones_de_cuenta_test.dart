import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import 'package:checklizz/main.dart';

void main() {
  test('con la API real no se ofrecen las opciones de cuenta', () {
    final features = buildFeatures(GetIt.asNewInstance(), useMock: false);

    expect(features.createChangePassword, isNull);
    expect(features.createForgotPassword, isNull);
    expect(features.createRequestAccount, isNull);
  });

  test('en modo de prueba sí se ofrecen', () {
    final features = buildFeatures(GetIt.asNewInstance(), useMock: true);

    expect(features.createChangePassword, isNotNull);
    expect(features.createForgotPassword, isNotNull);
    expect(features.createRequestAccount, isNotNull);
  });
}
