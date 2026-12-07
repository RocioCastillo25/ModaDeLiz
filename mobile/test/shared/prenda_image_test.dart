import 'package:checklizz/shared/prenda_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  group('Foto de la prenda', () {
    testWidgets('sin dirección muestra el marcador y reserva su espacio', (tester) async {
      await tester.pumpWidget(_wrap(const PrendaImage(url: null, size: 80)));
      expect(find.byIcon(Icons.checkroom_rounded), findsOneWidget);
      expect(tester.getSize(find.byType(PrendaImage)), const Size(80, 80));
    });

    testWidgets('con dirección vacía muestra el marcador', (tester) async {
      await tester.pumpWidget(_wrap(const PrendaImage(url: '', size: 80)));
      expect(find.byIcon(Icons.checkroom_rounded), findsOneWidget);
    });

    testWidgets('mientras la foto carga se ve el marcador, sin saltos de tamaño', (tester) async {
      await tester.pumpWidget(
        _wrap(const PrendaImage(url: 'http://192.168.1.10:3000/fotos/1.jpg', size: 80)),
      );
      // Primer cuadro: la foto aún no llega.
      expect(find.byIcon(Icons.checkroom_rounded), findsOneWidget);
      expect(tester.getSize(find.byType(PrendaImage)), const Size(80, 80));
    });

    testWidgets('si la foto falla se queda el marcador y no hay error visible', (tester) async {
      await tester.pumpWidget(
        _wrap(const PrendaImage(url: 'http://192.168.1.10:3000/fotos/no-existe.jpg', size: 80)),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump();
      expect(find.byIcon(Icons.checkroom_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(PrendaImage)), const Size(80, 80));
    });
  });
}
