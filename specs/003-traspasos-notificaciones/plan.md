# Plan de implementación: Traspasos y notificaciones

**Rama**: `feature/mobile-traspasos-notificaciones` (carpeta de especificación `003-traspasos-notificaciones`) | **Fecha**: 2026-12-03 | **Especificación**: [spec.md](spec.md)

**Entrada**: Especificación de la funcionalidad en `specs/003-traspasos-notificaciones/spec.md`

## Resumen

Se agregan a la app tres bloques sobre la base de los sprints 1 y 2: la **solicitud de traspaso** desde la ficha (una o varias tallas y colores de una prenda, desde una sola sucursal de origen), **mis solicitudes con su detalle** (y la vista de solo lectura del gerente) y las **notificaciones** con indicador de no leídos. Se mantiene MVVM con `ChangeNotifier`, `get_it` y repositorios con versión real y simulada. Los avisos dentro de la app se obtienen consultando al servidor al abrir, al volver a primer plano y cada 30 segundos. El **push** (decisión de la aclaración) se diseña detrás de una interfaz propia `PushService`: se entrega primero todo lo que no depende de servicios externos y el adaptador real se activa cuando existan el proyecto de mensajería y el endpoint de registro del teléfono en el servidor.

## Contexto técnico

**Lenguaje/Versión**: Dart 3 con Flutter 3.47.2 (canal estable), igual que los sprints anteriores.

**Dependencias principales**: las de los sprints 1 y 2 más, **solo para el push**, `firebase_core` y `firebase_messaging` (justificadas en [research.md](research.md), D1). El resto del sprint no agrega paquetes.

**Almacenamiento**: almacenamiento seguro solo para la sesión (sin cambios). No hay caché de traspasos ni de avisos. Nada nuevo se guarda en el teléfono salvo, opcionalmente, el token de mensajería para poder darlo de baja al cerrar sesión.

**Pruebas**: `flutter test` con repositorios simulados escritos a mano y un doble de `PushService`. Prueba física en el teléfono Android.

**Plataforma objetivo**: Android (APK de prueba); iPhone previsto, código base único (el push en iPhone exige equipo Apple y queda fuera de este sprint).

**Tipo de proyecto**: aplicación móvil.

**Metas de rendimiento**: solicitar un traspaso de una combinación en menos de 40 s con la ficha abierta (SC-001); estado de una solicitud en menos de 15 s desde la pantalla principal (SC-004); indicador de avisos al día en menos de 1 minuto (SC-005); listas que no congelan la pantalla.

**Restricciones**: la app no cambia estados; sin precios; sin modo sin conexión ni caché; textos en español; la sucursal destino sale de la sesión; la API aplica las reglas; no se modifican `api/`, `infra/` ni `web/`; sin archivos de secretos en el repositorio.

**Escala/Alcance**: 4 pantallas nuevas (solicitud, mis solicitudes, detalle, centro de avisos) más la lista del gerente (misma pantalla que "mis solicitudes" con otro origen de datos); unas 25 personas empleadas y 5 gerentes en 5 sucursales.

## Verificación de la constitución

*PUERTA: debe pasar antes de la investigación de la Fase 0. Se vuelve a verificar tras el diseño de la Fase 1.*

| Principio | Evaluación | Estado |
|-----------|------------|--------|
| I. Arquitectura y límites | Todo en `mobile/`; solo consume la API REST. **Se agregan dos paquetes (`firebase_core`, `firebase_messaging`) por la decisión de usar push**, justificados y documentados en `research.md`; el servicio externo (mensajería en la nube) se documenta ahí, como pide VII.5. No se modifican `api/` ni `infra/`: lo que falta en el servidor se pide como propuesta (`contracts/push-dispositivos-propuesta.md`). | Cumple con matiz (ver abajo) |
| II. MVVM con ChangeNotifier | Un ViewModel por pantalla; los ViewModels no importan `material.dart`; el ciclo de vida de la app lo observa la capa de vista y avisa al ViewModel. | Cumple |
| III. Estructura, patrones y DI | Carpetas `features/traspasos` y `features/notificaciones` (ya listadas en la constitución); repositorios real y simulado; Adapter para `PushService` y para DTO a modelo; `get_it` por constructor. | Cumple |
| IV. Autenticación y sesión | Se reutiliza el interceptor con renovación de sesión del Sprint 2; 401 y 403 igual que antes; el teléfono se da de baja del push al cerrar sesión. | Cumple |
| V. Roles y permisos | La sucursal destino sale de la sesión. El gerente ve la lista de su sucursal pero no actúa (aclaración); la app oculta opciones por rol y la API decide. | Cumple |
| VI. Inventario, ventas y escáner | No cambian; la ficha solo gana la acción de traspaso. | Cumple |
| VII. Traspasos y notificaciones | Solicitud con prenda, talla, color, cantidad y origen; cantidades positivas; la app solo muestra estados; el empleado ve solo sus solicitudes; el mecanismo de aviso se define aquí (dentro de la app como base, push como segundo canal) y el servicio externo se justifica. | Cumple |
| VIII. Errores y estados | Cargando, con datos, vacío y error con reintento; sin conexión se bloquea el envío; botón deshabilitado en curso. | Cumple |
| IX y X. Interfaz y diseño | Colores solo desde `core/theme`; estados con texto e ícono además del color; reducir movimiento respetado. | Cumple |
| XI. Pruebas | ViewModels de solicitud, listas, detalle y avisos sin interfaz, con casos 401, 403 y 409. | Cumple |

**Matiz (principio I)**: el push introduce un servicio externo y dos paquetes. La decisión la tomó el equipo en `/speckit.clarify` y no viola la constitución mientras se justifique y documente (`research.md` D1). El riesgo es de calendario, no de arquitectura: depende de piezas de otros integrantes. Por eso el plan separa el push en su propia fase, con respaldo (FR-035).

**Evaluación tras el diseño de la Fase 1**: sin cambios; el diseño no introduce violaciones.

## Estructura del proyecto

### Documentación (esta funcionalidad)

```text
specs/003-traspasos-notificaciones/
├── plan.md              # Este archivo
├── research.md          # Fase 0
├── data-model.md        # Fase 1
├── quickstart.md        # Fase 1
├── contracts/           # Fase 1
│   ├── traspasos-notificaciones-api.md
│   ├── push-dispositivos-propuesta.md
│   └── internal-interfaces.md
├── checklists/
│   └── requirements.md
└── tasks.md             # Fase 2 (lo crea /speckit.tasks)
```

### Código fuente (raíz del repositorio)

Lo nuevo va marcado con `+`; lo existente que cambia, con `~`.

```text
mobile/
├── pubspec.yaml                                   ~ firebase_core, firebase_messaging (fase de push)
├── android/                                       ~ plugin de servicios de Google, solo si existe la configuración local
├── lib/
│   ├── app.dart                                   ~ rutas nuevas y observador del ciclo de vida
│   ├── main.dart                                  ~ arranque opcional de Firebase
│   ├── core/
│   │   ├── di/service_locator.dart                ~ registra repositorios, servicios y ViewModels nuevos
│   │   └── theme/app_colors.dart                  ~ (solo si hace falta un color de estado)
│   ├── data/
│   │   ├── models/                                + traspaso.dart, notificacion.dart
│   │   ├── dto/                                   + traspaso_dto.dart, notificacion_dto.dart
│   │   ├── repositories/                          + traspaso_repository.dart, notificacion_repository.dart,
│   │   │                                            push_registration_repository.dart (+ api y mock de cada uno)
│   │   │                                          + transfer_failure.dart
│   │   └── services/                              + transfer_service.dart, notification_service.dart,
│   │                                                push_service.dart (interfaz), firebase_push_service.dart (fase de push)
│   ├── features/
│   │   ├── home/                                  ~ accesos nuevos e indicador de avisos
│   │   ├── ficha_prenda/                          ~ "Solicitar traspaso" habilitado
│   │   ├── traspasos/                             + solicitud_sheet.dart, solicitud_view_model.dart,
│   │   │                                            mis_solicitudes_view.dart, mis_solicitudes_view_model.dart,
│   │   │                                            traspaso_detalle_view.dart, traspaso_detalle_view_model.dart
│   │   └── notificaciones/                        + notificaciones_view.dart, notificaciones_view_model.dart
│   └── shared/                                    + traspaso_status_badge.dart, notification_badge.dart
└── test/
    ├── features/{traspasos,notificaciones}/       + pruebas de ViewModels
    ├── data/{traspaso,notificacion}_*_test.dart   + servicio, repositorios y DTO reales
    └── helpers/fake_push_service.dart             + doble de PushService
```

**Decisión de estructura**: se conserva la organización de los sprints anteriores. La navegación sigue con `Navigator`. El indicador de avisos y la consulta periódica viven en un `NotificacionesViewModel` único (singleton perezoso) que se limpia al cerrar sesión; las demás pantallas crean su ViewModel por pantalla abierta, como en el Sprint 2.

## Seguimiento de complejidad

| Cambio | Por qué hace falta | Alternativa más simple descartada |
|--------|--------------------|-----------------------------------|
| Dos paquetes nuevos (`firebase_core`, `firebase_messaging`) | Decisión del equipo de entregar push además de los avisos dentro de la app | Solo avisos dentro de la app (cumple el objetivo pero no la decisión) |
| Fase de push separada y condicionada | El servidor y el servicio de mensajería son de otros integrantes y aún no existen | Bloquear todo el sprint esperando el push |
| `NotificacionesViewModel` único con temporizador | El indicador debe actualizarse sin abrir la pantalla de avisos | Consultar solo al abrir el centro de avisos (incumple FR-017 y FR-018) |
