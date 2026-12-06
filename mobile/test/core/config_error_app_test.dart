import 'package:checklizz/core/config/config_error_app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('muestra el aviso de configuración sin detalles técnicos', (tester) async {
    await tester.pumpWidget(
      const ConfigErrorApp(message: 'La dirección del sistema (API) no está configurada.'),
    );
    expect(find.textContaining('no está configurada'), findsOneWidget);
    expect(find.textContaining('Avisa al equipo'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);
  });
}
