import 'package:checklizz/core/theme/app_colors.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// Razón de contraste de WCAG entre dos colores opacos.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final light = la > lb ? la : lb;
  final dark = la > lb ? lb : la;
  return (light + 0.05) / (dark + 0.05);
}

void main() {
  const pinkBackground = AppColors.backgroundStart;
  const white = AppColors.backgroundEnd;

  group('Contraste del texto (mínimo 4,5:1)', () {
    test('el texto blanco se lee en todo el botón principal', () {
      for (final color in AppColors.primaryGradient.colors) {
        expect(_contrast(AppColors.onPrimary, color), greaterThanOrEqualTo(4.5),
            reason: 'texto blanco sobre $color');
      }
    });

    test('el texto rosa se lee sobre el fondo rosa y sobre blanco', () {
      expect(_contrast(AppColors.pinkText, pinkBackground), greaterThanOrEqualTo(4.5));
      expect(_contrast(AppColors.pinkText, white), greaterThanOrEqualTo(4.5));
    });

    test('el texto blanco sobre insignias rosa se lee', () {
      expect(_contrast(AppColors.onPrimary, AppColors.pinkText), greaterThanOrEqualTo(4.5));
    });

    test('el ámbar de los avisos se lee sobre el fondo rosa y sobre blanco', () {
      expect(_contrast(AppColors.amber, pinkBackground), greaterThanOrEqualTo(4.5));
      expect(_contrast(AppColors.amber, white), greaterThanOrEqualTo(4.5));
    });

    test('el texto principal y el secundario se leen sobre ambos fondos', () {
      for (final text in [AppColors.textPrimary, AppColors.textSecondary]) {
        expect(_contrast(text, pinkBackground), greaterThanOrEqualTo(4.5));
        expect(_contrast(text, white), greaterThanOrEqualTo(4.5));
      }
    });

    test('el rojo de error se lee sobre blanco', () {
      expect(_contrast(AppColors.danger, white), greaterThanOrEqualTo(4.5));
    });
  });

  group('Contraste de componentes (mínimo 3:1)', () {
    test('el borde de los campos se distingue sobre blanco', () {
      expect(_contrast(AppColors.fieldBorder, white), greaterThanOrEqualTo(3));
    });
  });
}
