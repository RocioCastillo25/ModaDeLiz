import 'package:checklizz/data/models/stock_item.dart';
import 'package:checklizz/shared/stock_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  group('Señal de existencia', () {
    testWidgets('agotado muestra texto e ícono, no solo color', (tester) async {
      await tester.pumpWidget(
        _wrap(const StockBadge(quantity: 0, level: StockLevel.outOfStock)),
      );
      expect(find.text('Agotado'), findsOneWidget);
      expect(find.byIcon(Icons.remove_circle_outline), findsOneWidget);
    });

    testWidgets('stock bajo muestra la cantidad, el texto y un ícono de aviso', (tester) async {
      await tester.pumpWidget(
        _wrap(const StockBadge(quantity: 2, level: StockLevel.low)),
      );
      expect(find.text('2 · Stock bajo'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    });

    testWidgets('con piezas suficientes no muestra la señal de stock bajo', (tester) async {
      await tester.pumpWidget(
        _wrap(const StockBadge(quantity: 9, level: StockLevel.available)),
      );
      expect(find.textContaining('Stock bajo'), findsNothing);
      expect(find.textContaining('Agotado'), findsNothing);
      expect(find.text('9 · Disponible'), findsOneWidget);
    });

    testWidgets('la semántica describe la cantidad y el estado', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _wrap(const StockBadge(quantity: 2, level: StockLevel.low)),
      );
      expect(find.bySemanticsLabel('2 piezas, Stock bajo'), findsOneWidget);
      handle.dispose();
    });
  });
}
