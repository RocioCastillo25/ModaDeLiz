# Tareas: Traspasos y notificaciones

**Entrada**: Documentos de diseño en `specs/003-traspasos-notificaciones/`

**Requisitos previos**: `plan.md`, `spec.md`, `research.md`, `data-model.md`, `contracts/`, `quickstart.md`

**Pruebas**: SÍ se incluyen. La constitución (principio XI) exige probar los ViewModels sin interfaz y con repositorios simulados, y cubrir los errores 401, 403 y 409. Las pruebas de cada historia se escriben primero y deben fallar antes de implementar.

**Organización**: Las tareas se agrupan por historia de usuario para implementar y probar cada una de forma independiente. Se construye sobre los Sprints 1 y 2; no se reimplementan el inicio de sesión, la renovación de sesión, la ficha ni el tema.

**Plazo**: el sprint cierra el 5 de diciembre y la entrega final es el 11 de diciembre. Por eso el trabajo se ordena en incrementos que se pueden subir por separado y **el push va al final y condicionado** a piezas de otros integrantes (fase 8).

## Formato: `[ID] [P?] [Historia] Descripción`

- **[P]**: se puede ejecutar en paralelo (archivos distintos, sin dependencias pendientes)
- **[US#]**: historia de usuario de `spec.md`: US1 solicitar traspaso, US2 mis solicitudes y detalle, US3 avisos (incluye el push), US4 traspasos de mi sucursal (gerente)
- Todas las rutas son relativas a la raíz del repositorio; el código vive en `mobile/`
- Cada campo con restricciones cita `data-model.md` con su `Entidad.campo`

## Convenciones de rutas

- Código: `mobile/lib/` (capas `core/`, `data/`, `features/`, `shared/`)
- Pruebas: `mobile/test/`
- Identificadores y archivos de código en inglés; comentarios, textos de interfaz y nombres de pruebas en español

---

## Fase 1: Preparación (infraestructura compartida)

**Propósito**: dejar lista la configuración que no depende de nadie

- [X] T001 [P] Excluir `google-services.json` y archivos de credenciales de mensajería en `mobile/.gitignore` para que la configuración local de Firebase nunca se suba (`research.md` D1)
- [X] T002 [P] Agregar `patch` a `ApiClient` en `mobile/lib/core/network/api_client.dart` (con cuerpo opcional y devolviendo el JSON), necesario para `PATCH /notificaciones/{id}/leida`, y cubrirlo en `mobile/test/core/auth_interceptor_test.dart`

---

## Fase 2: Fundamentos (prerrequisitos bloqueantes)

**Propósito**: modelos, DTO, errores, servicios, repositorios y DI que necesitan todas las historias

**⚠️ CRÍTICO**: ninguna historia puede empezar hasta terminar esta fase

### Pruebas de los fundamentos (escribir primero; deben fallar)

- [X] T003 [P] Prueba de `TransferStatus`, `Transfer` y `TransferLine` en `mobile/test/data/transfer_model_test.dart`: conversión desde y hacia `SOLICITADO`, `APROBADO`, `RECHAZADO`, `EN_CAMINO` y `RECIBIDO`; estado desconocido falla con `TransferFailureType.server`; `totalPieces`; `isMine`; DTO sin motivo ni historial
- [X] T004 [P] Prueba de `AppNotification` y su DTO en `mobile/test/data/notification_model_test.dart`: `transferId` opcional, tipo desconocido se conserva con ícono genérico, datos incompletos fallan
- [X] T005 [P] Prueba de `TransferService` y `ApiTraspasoRepository` con adaptador HTTP falso en `mobile/test/data/transfer_service_test.dart`: `estado` como parámetro solo si hay filtro, `POST /traspasos` envía `idSucursalOrigen` y `detalle` y nunca el destino, y se traducen 201, 400, 403, 404, 409, sin conexión y 5xx
- [X] T006 [P] Prueba de `NotificationService` y `ApiNotificacionRepository` en `mobile/test/data/notification_service_test.dart`: resumen, lista (`soloNoLeidas`, `limite`), marcar una y marcar todas, y errores traducidos

### Implementación de los fundamentos

- [X] T007 [P] Crear `TransferStatus`, `Transfer`, `TransferLine`, `TransferRequest` y `RequestLine` en `mobile/lib/data/models/transfer.dart` según `data-model.md` Estado de un traspaso, Traspaso (`Transfer.status`, `Transfer.requesterId`), Línea de traspaso (`TransferLine.quantity`) y Solicitud de traspaso (`TransferRequest.lines`, `RequestLine.quantity`); sin motivo de rechazo ni historial
- [X] T008 [P] Crear `AppNotification` y `NotificationType` en `mobile/lib/data/models/app_notification.dart` según `data-model.md` Notificación (`AppNotification.transferId` opcional, `AppNotification.type`)
- [X] T009 [P] Crear los DTO en `mobile/lib/data/dto/traspaso_dto.dart` y `mobile/lib/data/dto/notificacion_dto.dart` (Adapter de `snake_case` a modelo; datos incompletos fallan con `TransferFailureType.server`)
- [X] T010 [P] Crear `TransferFailure` y `TransferFailureType` en `mobile/lib/data/repositories/transfer_failure.dart` con los tipos y mensajes de `data-model.md` Errores de traspasos, sin detalles técnicos
- [X] T011 [P] Crear `TransferService` en `mobile/lib/data/services/transfer_service.dart` con `GET /traspasos`, `GET /traspasos/{id}` y `POST /traspasos` (nunca envía el destino), según `contracts/traspasos-notificaciones-api.md`
- [X] T012 [P] Crear `NotificationService` en `mobile/lib/data/services/notification_service.dart` con `GET /notificaciones/resumen`, `GET /notificaciones`, `PATCH /notificaciones/{id}/leida` y `POST /notificaciones/marcar-leidas`
- [X] T013 [P] Crear las interfaces `TraspasoRepository` y `NotificacionRepository` en `mobile/lib/data/repositories/traspaso_repository.dart` y `mobile/lib/data/repositories/notificacion_repository.dart` según `contracts/internal-interfaces.md`
- [X] T014 Crear `ApiTraspasoRepository` y `ApiNotificacionRepository` en `mobile/lib/data/repositories/api_transfer_repositories.dart` que traducen `ApiException` a `TransferFailure` (404 a `notFound`, 409 a `insufficientStock`, 403 a `forbidden`, 400 a `invalid`, red a `network`, 5xx a `server`)
- [X] T015 [P] Crear los repositorios simulados y su almacén compartido en `mobile/lib/data/repositories/mock_transfer_repositories.dart` con traspasos en los 5 estados, de varios solicitantes (incluido el usuario de ejemplo) y sucursales, una solicitud que se agrega en memoria al enviar, avisos leídos y no leídos, y un método de pruebas que hace "llegar" un aviso nuevo
- [X] T016 [P] Crear el widget compartido `TraspasoStatusBadge` en `mobile/lib/shared/traspaso_status_badge.dart`: texto en español e ícono propios por estado, con colores solo desde `core/theme`
- [X] T017 Registrar en `mobile/lib/core/di/service_locator.dart` los servicios y los repositorios (real o simulado según `USE_MOCK`) y ampliar `mobile/test/core/service_locator_test.dart`

**Punto de control**: fundamentos listos; las historias pueden empezar.

---

## Fase 3: Historia de usuario 1 - Solicitar traspaso desde la ficha (Prioridad: P1) 🎯 MVP

**Objetivo**: solicitar piezas de una prenda a otra sucursal, con una o varias combinaciones de talla y color, confirmación y manejo de errores.

**Prueba independiente**: con datos de ejemplo, abrir una ficha, tocar "Solicitar traspaso", elegir origen, agregar líneas, confirmar y ver que la solicitud queda en "Solicitado".

### Pruebas de la historia 1 (escribir primero)

- [X] T018 [P] [US1] Prueba de `SolicitudViewModel` en `mobile/test/features/traspasos/solicitud_view_model_test.dart`: orígenes solo con piezas y nunca la sucursal propia; líneas solo con existencias del origen; sin combinaciones repetidas; cantidad vacía, cero, negativa o decimal no se envía (`RequestLine.quantity`); al menos una y como máximo 50 líneas (`TransferRequest.lines`); cambiar el origen vacía las líneas; aviso sin bloqueo si supera la existencia visible; confirmación; envío correcto; doble envío; sin conexión; 409 con existencia vigente y sin crear nada; 403

### Implementación de la historia 1

- [X] T019 [US1] Crear `SolicitudViewModel` en `mobile/lib/features/traspasos/solicitud_view_model.dart` con estados `editing`, `confirming`, `submitting`, `done`, `error` e `insufficient`; arma la lista de líneas (`TransferRequest.lines`, `RequestLine.quantity`: sin repetir talla y color, entre 1 y 50 líneas), toma el destino de la sesión y, ante un 409, consulta la ficha para informar la existencia vigente; sin importar `material.dart`
- [X] T020 [US1] Crear la hoja de solicitud en `mobile/lib/features/traspasos/solicitud_sheet.dart`: sucursal de origen, lista de líneas con agregar y quitar, campo de cantidad por línea, avisos, paso de confirmación con todas las líneas, origen y destino, botón deshabilitado en curso y estado final "Solicitado" con acceso a ver el detalle
- [X] T021 [US1] Habilitar "Solicitar traspaso" en `mobile/lib/features/ficha_prenda/ficha_view.dart` (sustituye al botón deshabilitado) y agregar a `mobile/lib/features/ficha_prenda/ficha_view_model.dart` las sucursales distintas de la propia con existencia de la prenda; si no hay ninguna, mostrar un mensaje claro
- [X] T022 [US1] Conectar la hoja en `mobile/lib/app.dart` (nueva fábrica en `FeatureFactory` y apertura desde la ficha) y registrar `SolicitudViewModel` en `mobile/lib/core/di/service_locator.dart`
- [X] T023 [US1] Prueba de recorrido en `mobile/test/app_test.dart`: desde la ficha se solicita un traspaso con dos líneas, se valida una cantidad inválida, se confirma y se ve "Solicitado"

**Punto de control**: se puede solicitar un traspaso con datos de ejemplo.

---

## Fase 4: Historia de usuario 2 - Ver mis solicitudes y su detalle (Prioridad: P1)

**Objetivo**: listar las solicitudes del usuario con filtro por estado y ver el detalle de cada una.

**Prueba independiente**: con solicitudes de ejemplo en los 5 estados, abrir "Mis solicitudes", filtrar, abrir una y comprobar estado con texto e ícono.

### Pruebas de la historia 2 (escribir primero)

- [X] T024 [P] [US2] Prueba de `MisSolicitudesViewModel` en `mobile/test/features/traspasos/mis_solicitudes_view_model_test.dart`: solo las del usuario (`Transfer.requesterId`), más recientes primero, filtro por estado y quitarlo, estado vacío, error con reintento, actualización y modo de sucursal sin filtrar por usuario
- [X] T025 [P] [US2] Prueba de `TraspasoDetalleViewModel` en `mobile/test/features/traspasos/traspaso_detalle_view_model_test.dart`: carga, no encontrado, error con reintento, actualización que refleja el estado vigente y `approverName` ausente

### Implementación de la historia 2

- [X] T026 [US2] Crear `MisSolicitudesViewModel` en `mobile/lib/features/traspasos/mis_solicitudes_view_model.dart` con estados `loading`, `data`, `empty` y `error`, filtro de estado y dos modos (`mine` y `branch`) según `research.md` D5
- [X] T027 [US2] Crear `TraspasoDetalleViewModel` en `mobile/lib/features/traspasos/traspaso_detalle_view_model.dart` con estados `loading`, `data` y `error`
- [X] T028 [US2] Crear `MisSolicitudesView` en `mobile/lib/features/traspasos/mis_solicitudes_view.dart`: filtro por estado, lista por bloques con prenda, cantidad, origen, estado (con `TraspasoStatusBadge`) y fecha, jalar para actualizar y estados cargando, vacío y error con reintento
- [X] T029 [US2] Crear `TraspasoDetalleView` en `mobile/lib/features/traspasos/traspaso_detalle_view.dart`: líneas (prenda, talla, color y cantidad), origen y destino, solicitante, aprobador si existe, fechas de solicitud y de última actualización y estado con texto e ícono; sin botones de acción
- [X] T030 [US2] En `mobile/lib/features/home/home_view_model.dart` y `mobile/lib/features/home/home_view.dart`, reemplazar "Traspasos, próximamente" por "Mis solicitudes" habilitado; agregar rutas y fábricas en `mobile/lib/app.dart` y los registros en `mobile/lib/core/di/service_locator.dart`; conectar "Ver detalle" de la hoja de solicitud (T020) con `TraspasoDetalleView`
- [X] T031 [US2] Pruebas de recorrido en `mobile/test/app_test.dart` y `mobile/test/features/home/home_view_model_test.dart`: pantalla principal a "Mis solicitudes", filtro, detalle y vuelta

**Punto de control**: se solicita y se consulta el estado con datos de ejemplo (MVP).

---

## Fase 5: Historia de usuario 3 - Avisos dentro de la app (Prioridad: P1)

**Objetivo**: indicador de avisos sin leer en la pantalla principal, centro de avisos y apertura del detalle.

**Prueba independiente**: con avisos de ejemplo, ver el indicador, abrir el centro, tocar un aviso y comprobar que abre el detalle y baja el indicador.

### Pruebas de la historia 3 (escribir primero)

- [X] T032 [P] [US3] Prueba de `NotificacionesViewModel` en `mobile/test/features/notificaciones/notificaciones_view_model_test.dart` (con tiempo simulado): consulta al iniciar y cada 30 segundos solo en primer plano, `pause()` y `resume()`, el indicador conserva el último valor o se oculta si la consulta falla, un aviso nuevo sube el contador, sin duplicados por identificador, abrir un aviso lo marca leído y abre su traspaso (`AppNotification.transferId`), aviso sin traspaso solo queda leído, marcar todo, estado vacío y error con reintento, y `reset()` al cerrar sesión

### Implementación de la historia 3

- [X] T033 [US3] Crear `NotificacionesViewModel` único en `mobile/lib/features/notificaciones/notificaciones_view_model.dart` según `contracts/internal-interfaces.md`: temporizador de 30 segundos, `start()`, `stop()`, `resume()`, `pause()`, `refreshSummary()`, `loadList()`, `open(notification)`, `markAllRead()` y `reset()`; sin importar `material.dart`
- [X] T034 [P] [US3] Crear el widget compartido `NotificationBadge` en `mobile/lib/shared/notification_badge.dart` (número de avisos con etiqueta accesible, oculto en cero o sin dato)
- [X] T035 [US3] Crear `NotificacionesView` en `mobile/lib/features/notificaciones/notificaciones_view.dart`: lista de avisos con mensaje y fecha, los no leídos con texto e ícono además del color, "Marcar todo como leído", jalar para actualizar y estados vacío y error con reintento; tocar un aviso abre el detalle
- [X] T036 [US3] En `mobile/lib/features/home/home_view_model.dart` y `mobile/lib/features/home/home_view.dart`, agregar el acceso "Notificaciones" con el indicador
- [X] T037 [US3] En `mobile/lib/app.dart`, observar el ciclo de vida de la app (`AppLifecycleListener`) y avisar a `NotificacionesViewModel` (`resume()` y `pause()`); iniciarlo al iniciar sesión y limpiarlo al cerrarla con `SessionViewModel.addCleanup`; registrarlo como singleton perezoso en `mobile/lib/core/di/service_locator.dart`
- [X] T038 [US3] Pruebas de recorrido en `mobile/test/app_test.dart`: indicador en la pantalla principal, centro de avisos, tocar un aviso abre el detalle y baja el indicador, y "Marcar todo como leído" lo deja en cero

**Punto de control**: los avisos dentro de la app funcionan con datos de ejemplo.

---

## Fase 6: Historia de usuario 4 - Traspasos de mi sucursal, gerente (Prioridad: P3)

**Objetivo**: el gerente ve en solo lectura los traspasos donde su sucursal es origen o destino.

**Prueba independiente**: entrar como gerente de ejemplo, abrir "Traspasos de mi sucursal", ver la lista y un detalle sin botones de acción.

- [X] T039 [P] [US4] Pruebas en `mobile/test/features/home/home_view_model_test.dart` y `mobile/test/features/traspasos/mis_solicitudes_view_model_test.dart`: el acceso solo existe para el rol de gerente, el modo `branch` muestra todo lo que devuelve la API y las del gerente se separan de las de su sucursal
- [X] T040 [US4] Agregar `HomeSectionId.branchTransfers` y mostrarlo solo para gerentes en `mobile/lib/features/home/home_view_model.dart` y `mobile/lib/features/home/home_view.dart`
- [X] T041 [US4] Abrir `MisSolicitudesView` en modo `branch` desde `mobile/lib/app.dart` y agregar en `mobile/lib/features/traspasos/traspaso_detalle_view.dart` la leyenda "Las acciones sobre el traspaso se hacen en la página web" para el gerente, sin botones de acción
- [X] T042 [US4] Prueba de recorrido en `mobile/test/app_test.dart` con `demo.encargado`: aparece el acceso, la lista, el detalle sin acciones, y con `demo.vendedor` no aparece

**Punto de control**: el gerente ve los traspasos de su sucursal.

---

## Fase 7: Pulido y verificación (sin push)

**Propósito**: cerrar el sprint con lo que no depende de otros integrantes

- [X] T043 [P] Ejecutar `flutter analyze` y `flutter test`; corregir avisos y fallas
- [X] T044 [P] Revisar que ninguna pantalla importe `dio` ni un Service, que no haya colores sueltos, que no aparezcan precios ni mensajes técnicos (SC-008) y que las animaciones nuevas respeten `MediaQuery.disableAnimations`
- [X] T045 Probar en el teléfono con datos de ejemplo los escenarios de `quickstart.md` secciones 2 y 4
- [ ] T046 Probar contra Keycloak y la API reales según `quickstart.md` sección 3 y confirmar con el Integrante 1 los puntos abiertos de `contracts/traspasos-notificaciones-api.md` (`usuario_solicita`, 409, motivo e historial)
- [ ] T047 [P] Actualizar `specs/003-traspasos-notificaciones/contracts/traspasos-notificaciones-api.md` y `research.md` con lo que resulte de la prueba real
- [X] T048 [P] Tomar las capturas (solicitud, lista, detalle, avisos y gerente), sin datos personales en la barra de estado ni en el panel de notificaciones, y crear la bitácora del Sprint 3 en `docs/evidencia/sprint-3/`
- [X] T049 Generar el APK de prueba para la dueña y probarlo en un teléfono físico
- [ ] T050 Abrir el Pull Request a `develop` desde `feature/mobile-traspasos-notificaciones` y coordinar la etiqueta `v0.3.0` con el Integrante 4

---

## Fase 8: Notificaciones push (historia 3, segunda parte) — condicionada

**Propósito**: entregar las notificaciones del teléfono. Las tareas T051 a T055 no dependen de nadie y se pueden hacer antes; **T056 y T057 están BLOQUEADAS** hasta que existan el proyecto de mensajería, el archivo de configuración y el soporte del servidor (`contracts/push-dispositivos-propuesta.md`).

### Pruebas y partes independientes

- [ ] T051 [P] [US3] Prueba de la lógica de push en `mobile/test/features/notificaciones/push_view_model_test.dart` con `FakePushService`: el permiso solo se pide tras la explicación, concedido obtiene el token y lo registra, negado no registra nada, un `false` de registro (servidor sin soporte, 404) no muestra error, al cerrar sesión se da de baja, tocar la notificación abre el detalle (`openedTransfers`) y no se duplica el aviso
- [ ] T052 [P] [US3] Crear la interfaz `PushService`, `PushPermission` y `NoopPushService` en `mobile/lib/data/services/push_service.dart` y el doble `FakePushService` en `mobile/test/helpers/fake_push_service.dart`
- [ ] T053 [P] [US3] Crear `PushRegistrationRepository` con versión real (`ApiPushRegistrationRepository`, `POST /dispositivos` y `DELETE /dispositivos/{token}` de la propuesta; `PushToken.token` nunca se imprime) y simulada en `mobile/lib/data/repositories/push_registration_repository.dart`; un 404 devuelve `false` sin error
- [ ] T054 [US3] Crear la lógica de push en `mobile/lib/features/notificaciones/push_view_model.dart`: explicación previa, permiso, registro al iniciar sesión, baja al cerrar sesión y apertura del detalle al tocar la notificación; mostrar la explicación en `mobile/lib/features/home/home_view.dart` solo la primera vez y registrar todo en `mobile/lib/core/di/service_locator.dart`
- [ ] T055 [US3] Conectar `PushViewModel` con `SessionViewModel.addCleanup` y con la navegación en `mobile/lib/app.dart`, usando `NoopPushService` por defecto; prueba de recorrido en `mobile/test/app_test.dart` con el doble

### Bloqueadas por otros integrantes

- [ ] T056 [US3] BLOQUEADA (Integrantes 1 y 2): agregar `firebase_core` y `firebase_messaging` a `mobile/pubspec.yaml`, aplicar el plugin de servicios de Google en `mobile/android/` solo si existe `mobile/android/app/google-services.json`, declarar `POST_NOTIFICATIONS` en `mobile/android/app/src/main/AndroidManifest.xml`, crear `FirebasePushService` en `mobile/lib/data/services/firebase_push_service.dart` (único archivo que importa `firebase_messaging`) y proteger el arranque de Firebase en `mobile/lib/main.dart` para que un fallo no impida abrir la app
- [ ] T057 [US3] BLOQUEADA (Integrantes 1 y 2): probar el push de extremo a extremo según `quickstart.md` sección 5, con la web cambiando el estado, y agregar capturas a la bitácora

---

## Dependencias y orden de ejecución

- **Fase 1** primero (T001 y T002 son independientes); **Fase 2** bloquea todas las historias.
- **US1** (solicitar) y **US2** (lista y detalle) forman el MVP; US1 se conecta con el detalle en T030.
- **US3** (avisos) depende de los fundamentos y del detalle de US2 para abrir un aviso (T035).
- **US4** (gerente) depende de US2 (reutiliza lista y detalle).
- **Fase 7** al final de lo que no es push; T045 y T046 requieren teléfono y, la segunda, los servicios del Integrante 2.
- **Fase 8**: T051 a T055 pueden hacerse en cualquier momento después de la Fase 2; T056 y T057 esperan a otros integrantes.

### Oportunidades de paralelismo

- Fase 2: T003 a T006 (pruebas) y T007 a T013, T015 y T016 son archivos distintos.
- Con la Fase 2 terminada: T018 (US1), T024 y T025 (US2), T032 (US3) y T039 (US4) se pueden escribir en paralelo.
- T051 a T053 (push) son independientes del resto.

## Estrategia de implementación

1. **Primer Pull Request, MVP (Fases 1 a 4)**: solicitar traspaso y consultar sus solicitudes y su detalle, con datos de ejemplo. Es lo más visible para la dueña.
2. **Segundo Pull Request (Fases 5 y 6)**: avisos dentro de la app y vista del gerente.
3. **Prueba real y cierre (Fase 7)**: prueba con los servicios del Integrante 2, capturas, APK y `v0.3.0`.
4. **Push (Fase 8)**: la parte independiente (T051 a T055) puede ir en el segundo Pull Request; la parte bloqueada (T056 y T057) se hace solo cuando los Integrantes 1 y 2 entreguen sus piezas. Si no llegan antes del 11 de diciembre, la entrega sale sin push y la app sigue funcionando con los avisos dentro de ella (FR-035).

Cada punto de control deja la app en un estado que se puede probar y subir por separado.
