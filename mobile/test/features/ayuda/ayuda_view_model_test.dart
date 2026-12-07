import 'package:checklizz/features/ayuda/ayuda_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AyudaViewModel vm;

  setUp(() => vm = AyudaViewModel(version: '1.2.0'));
  tearDown(() => vm.dispose());

  group('Contenido de la ayuda', () {
    test('explica las cuatro tareas: buscar, escanear, descontar y solicitar un traspaso', () {
      expect(vm.topics.map((t) => t.id), [
        AyudaTopicId.search,
        AyudaTopicId.scan,
        AyudaTopicId.sale,
        AyudaTopicId.transfer,
      ]);
    });

    test('cada tema tiene título y al menos tres pasos', () {
      for (final topic in vm.topics) {
        expect(topic.title.trim(), isNotEmpty);
        expect(topic.steps.length, greaterThanOrEqualTo(3),
            reason: 'el tema "${topic.title}" debe explicar el procedimiento');
        for (final step in topic.steps) {
          expect(step.trim(), isNotEmpty);
        }
      }
    });

    test('los textos no mencionan precios, que la app no maneja', () {
      for (final topic in vm.topics) {
        final text = '${topic.title} ${topic.steps.join(' ')}'.toLowerCase();
        expect(text.contains('\$'), isFalse);
        expect(text.contains('precio'), isFalse,
            reason: 'la app solo maneja cantidades de piezas');
      }
    });
  });

  group('Versión instalada', () {
    test('muestra la versión configurada', () {
      expect(vm.version, '1.2.0');
      expect(vm.versionLabel, 'Versión 1.2.0');
    });
  });

  group('Temas desplegables', () {
    test('al inicio ningún tema está abierto', () {
      expect(vm.expandedIndex, isNull);
    });

    test('abrir un tema cierra el anterior', () {
      vm.toggle(0);
      expect(vm.expandedIndex, 0);
      vm.toggle(2);
      expect(vm.expandedIndex, 2);
    });

    test('tocar el tema abierto lo cierra', () {
      vm.toggle(1);
      vm.toggle(1);
      expect(vm.expandedIndex, isNull);
    });

    test('un tema que no existe se ignora', () {
      vm.toggle(99);
      expect(vm.expandedIndex, isNull);
    });

    test('avisa a la vista cuando cambia el tema abierto', () {
      var notifications = 0;
      vm.addListener(() => notifications++);
      vm.toggle(0);
      vm.toggle(0);
      expect(notifications, 2);
    });
  });
}
