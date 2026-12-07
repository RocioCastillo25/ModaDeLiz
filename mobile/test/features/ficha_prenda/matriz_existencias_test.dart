import 'package:checklizz/data/models/stock_item.dart';
import 'package:checklizz/features/ficha_prenda/matriz_existencias.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

StockItem _item(int id, String branch, String name, String size, int quantity) =>
    StockItem(
      id: id,
      branchId: branch,
      branchName: name,
      size: size,
      color: 'Blanco',
      quantity: quantity,
    );

void main() {
  testWidgets('marca agotada, en el umbral, bajo el umbral y por encima según el umbral de la prenda', (tester) async {
    // Datos del caso real observado con la API (umbral de alerta 2).
    final stock = [
      _item(1, '1', 'Huauchinango', 'M', 6),
      _item(2, '1', 'Huauchinango', 'G', 2),
      _item(3, '2', 'Zacatlán', 'M', 1),
      _item(4, '3', 'Chignahuapan', 'M', 0),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MatrizExistencias(
              stock: stock,
              ownBranchId: '1',
              levelOf: (item) => item.levelFor(2),
            ),
          ),
        ),
      ),
    );
    expect(find.text('6 · Disponible'), findsOneWidget);
    expect(find.text('2 · Stock bajo'), findsOneWidget,
        reason: 'una cantidad igual al umbral cuenta como existencia baja');
    expect(find.text('1 · Stock bajo'), findsOneWidget);
    expect(find.text('Agotado'), findsOneWidget);
  });

  testWidgets('sin existencias registradas lo dice con claridad', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatrizExistencias(
            stock: const [],
            ownBranchId: '1',
            levelOf: (item) => item.levelFor(2),
          ),
        ),
      ),
    );
    expect(find.text('Esta prenda aún no tiene existencias registradas.'), findsOneWidget);
  });
}
