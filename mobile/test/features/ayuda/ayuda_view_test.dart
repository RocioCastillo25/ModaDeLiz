import 'package:checklizz/features/ayuda/ayuda_view.dart';
import 'package:checklizz/features/ayuda/ayuda_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<AyudaViewModel> _open(WidgetTester tester, {double textScale = 1}) async {
  tester.view.physicalSize = const Size(1080, 2000);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  final vm = AyudaViewModel(version: '1.2.0');
  addTearDown(vm.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: AyudaView(viewModel: vm),
      ),
    ),
  );
  return vm;
}

void main() {
  testWidgets('muestra los cuatro temas y la versión instalada', (tester) async {
    await _open(tester);
    expect(find.text('Ayuda'), findsOneWidget);
    expect(find.text('Buscar una prenda'), findsOneWidget);
    expect(find.text('Escanear una etiqueta'), findsOneWidget);
    expect(find.text('Descontar piezas'), findsOneWidget);
    expect(find.text('Solicitar un traspaso'), findsOneWidget);
    expect(find.text('Versión 1.2.0'), findsOneWidget);
  });

  testWidgets('al tocar un tema se ven sus pasos y al tocar otro se cierra el anterior', (tester) async {
    final vm = await _open(tester);
    final first = vm.topics[0];
    final second = vm.topics[1];

    await tester.tap(find.text(first.title));
    await tester.pump();
    expect(find.text(first.steps.first), findsOneWidget);

    await tester.tap(find.text(second.title));
    await tester.pump();
    expect(find.text(second.steps.first), findsOneWidget);
    expect(find.text(first.steps.first), findsNothing);
  });

  testWidgets('los pasos se numeran', (tester) async {
    final vm = await _open(tester);
    await tester.tap(find.text(vm.topics[2].title));
    await tester.pump();
    expect(find.text('1'), findsWidgets);
    expect(find.text('2'), findsWidgets);
  });

  testWidgets('con el texto del sistema muy ampliado no se desborda', (tester) async {
    final vm = await _open(tester, textScale: 2);
    final last = find.text(vm.topics[3].title);
    await tester.ensureVisible(last);
    await tester.pump();
    await tester.tap(last);
    await tester.pump();
    expect(find.text(vm.topics[3].steps.first), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el botón Volver cierra la pantalla', (tester) async {
    tester.view.physicalSize = const Size(1080, 2000);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final vm = AyudaViewModel(version: '1.0.0');
    addTearDown(vm.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(builder: (_) => AyudaView(viewModel: vm)),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Ayuda'), findsOneWidget);
    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    expect(find.text('Ayuda'), findsNothing);
  });
}
