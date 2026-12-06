# Línea base del Sprint 4 (app móvil)

Medida el 2026-12-06 sobre `develop` (commit `652ea07`), antes de cambiar código del Sprint 4.

| Dato | Resultado |
|---|---|
| Versión de Flutter | Flutter 3.47.2 • channel stable • https://github.com/flutter/flutter.git |
| `flutter analyze` (desde `mobile/`) | Sin problemas |
| `flutter test` (desde `mobile/`) | 399 pruebas, todas pasan |
| Versión de la app (`pubspec.yaml`) | 1.0.0+1 |

Comandos:

```text
cd mobile
flutter pub get
flutter analyze
flutter test
```

Los Sprints 1 a 3 están fusionados en `develop` (el Sprint 3 con el PR #66).
