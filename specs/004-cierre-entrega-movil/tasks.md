# Tareas: Pulido, validación y entrega de la app móvil

**Documentos de entrada**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md), [contracts/entorno-entrega.md](contracts/entorno-entrega.md), [quickstart.md](quickstart.md).

**Alcance**: cambios en `mobile/` y documentación/evidencia móvil. No modificar `api/`, `infra/` ni `web/`. La entrega es local (HTTP con la IP de la computadora, APK de depuración, sin firma ni HTTPS). No entregar el APK mientras falten la IP estable, el firewall abierto y el emisor del token aceptado en la API.

**Pruebas**: incluidas porque cada historia especifica pruebas independientes y criterios de aceptación.

## Fase 1: Preparación

**Propósito**: establecer una línea base antes de cambiar los flujos ya existentes.

- [X] T001 Ejecutar y registrar la línea base de `flutter analyze` y `flutter test` desde `mobile/`; guardar comandos, resultados y versión Flutter en `docs/evidencia/sprint-4-movil/linea-base.md`.
- [x] T002 [P] Confirmar y registrar con los responsables de infraestructura y API la IP estable de la computadora, los puertos de la API y de Keycloak, el firewall abierto y `ALLOWED_ISSUERS` con `http://<IP>:<puerto>/realms/checklizz`; actualizar únicamente `specs/004-cierre-entrega-movil/contracts/entorno-entrega.md` con datos no secretos, o marcar el bloqueo si aún no están disponibles. *(Entrega solo local: se usa la IP de la laptop de pruebas y `ALLOWED_ISSUERS` con esa IP; no hay computadora de tienda. 8 de diciembre.)*
- [x] T003 [P] Acordar con el equipo quién compila el APK de depuración y cómo se copia a los teléfonos (cable USB o transferencia directa), y cómo se habilita la instalación de orígenes desconocidos; sin llaves ni firma. La documentación del procedimiento queda centralizada en T033. *(El APK lo compila la persona de la app móvil y se instala por cable USB con `adb`; sin llaves ni firma. 8 de diciembre.)*

---

## Fase 2: Base compartida

**Propósito**: preparar verificación común y manejo seguro antes de validar historias sobre el servicio real.

- [X] T004 Añadir cobertura de configuración de entrega/mocks en `mobile/test/core/app_config_test.dart` o en la ubicación de prueba de configuración existente; comprobar que con `USE_MOCK=false` se rechazan URLs de API/Keycloak vacías o de marcador y que se aceptan direcciones `http://` y `https://`.
- [X] T005 Implementar una validación de configuración de entrega en `mobile/lib/core/config/app_config.dart` y el punto de arranque correspondiente para que una compilación con `USE_MOCK=false` no pueda arrancar con URLs de API o Keycloak vacías o de marcador (`.invalid`); **aceptar direcciones `http://` y `https://`** (la entrega local usa HTTP con la IP de la computadora) y no bloquear HTTP; conservar el uso de mocks en pruebas y desarrollo.
- [X] T006 [P] Añadir pruebas de regresión para configuración y selección de repositorios en `mobile/test/core/service_locator_test.dart` y `mobile/test/core/app_config_test.dart`, incluidas configuraciones de entrega inválidas y una dirección HTTP válida.
- [X] T007 [P] Crear el esqueleto de registro de aceptación, con dispositivo, versión, rol, red, resultado y referencia a evidencia sin credenciales ni datos personales, en `docs/evidencia/sprint-4-movil/plantilla-aceptacion.md`.

**Punto de control**: no validar ni entregar el APK real hasta resolver T002 y T003.

---

## Fase 3: Historia 1 — Usar la app con el sistema real (Prioridad: P1, MVP)

**Objetivo**: verificar que las funciones existentes usan servicios reales, reflejan cambios confirmados y aplican permisos por rol.

**Prueba independiente**: iniciar sesión con cuentas de empleado y gerente en el sistema local (HTTP con la IP de la computadora); buscar, abrir ficha y recorrer operaciones autorizadas. Confirmar que una operación aceptada aparece al consultar de nuevo y que un 403 no cierra la sesión.

### Pruebas para la Historia 1

- [X] T008 [P] [US1] Añadir pruebas de selección del repositorio real con `USE_MOCK=false` y de no exposición de datos de demo en `mobile/test/core/service_locator_test.dart` y `mobile/test/app_test.dart`.
- [ ] T009 [US1] Con los recorridos de traspasos y avisos del Sprint 3 ya integrados en `develop`, ejecutar en Android la prueba de aceptación por rol contra la API y Keycloak locales (HTTP) para login, inventario, ficha, venta, traspaso y avisos; registrar resultados en `docs/evidencia/sprint-4-movil/aceptacion-sistema-real.md`. *(Ronda parcial el 8 de diciembre con la API real en un teléfono: login, búsqueda, ficha, descuento, traspaso y avisos del empleado pasan; faltan escáner, gerente y administradora en el teléfono. Detalle en `docs/evidencia/sprint-4-movil/entrega-android.md`.)*
- [ ] T010 [US1] Verificar que un cambio confirmado se ve tras una nueva consulta y que una respuesta 403 informa falta de permiso conservando la sesión; registrar evidencia y cualquier defecto en el informe de T009.

### Implementación para la Historia 1

- [x] T011 [US1] Corregir únicamente defectos móviles de configuración/consumo real necesarios para cumplir los escenarios, dentro de `mobile/lib/core/`, `mobile/lib/data/` o `mobile/lib/features/`; no modificar contratos ni servicios del servidor. *(Defecto corregido el 8 de diciembre: `POST /ventas` devuelve la existencia sin el nombre de la sucursal y la app lo trataba como error; PR #79.)*
- [x] T012 [US1] Completar las pruebas fallidas de selección real, refresco de datos y conservación de sesión en `mobile/test/core/`, `mobile/test/data/` o las pruebas de feature correspondientes, sin duplicar reglas de autorización del servidor. *(Pruebas agregadas en el PR #79: respuesta real de la venta en el servicio y en el ViewModel; 488 pruebas pasan.)*

**Punto de control**: los recorridos de ambos roles deben mostrar datos reales y las mutaciones confirmadas deben reflejarse al consultar de nuevo.

---

## Fase 4: Historia 2 — Recuperarse de errores de conexión y sesión (Prioridad: P1)

**Objetivo**: explicar errores recuperables, preservar el contexto no sensible cuando sea posible y evitar repetir mutaciones inciertas.

**Prueba independiente**: simular desconexión, timeout, servicio no disponible, 401, 403 y 409 tanto en consulta como en escritura; comprobar mensajes y que una mutación incierta no se reenvía automáticamente.

### Pruebas para la Historia 2

- [X] T013 [P] [US2] Ampliar pruebas del cliente HTTP e interceptor para desconexión, timeout (10 s de conexión y 15 s de recepción), 401, 403 y errores de servicio en `mobile/test/core/auth_interceptor_test.dart` y las pruebas de `ApiClient` existentes (crear `mobile/test/core/api_client_test.dart` si no existe).
- [X] T014 [P] [US2] Añadir pruebas de ViewModel para respuesta de existencia insuficiente, reintento seguro y ausencia de repetición de venta/traspaso inciertos en `mobile/test/features/venta/venta_view_model_test.dart` y las pruebas de traspasos existentes.

### Implementación para la Historia 2

- [X] T015 [US2] Corregir el mapeo de excepciones y mensajes en español para desconexión, timeout, indisponibilidad, 401, 403 y 409 en `mobile/lib/core/network/` y `mobile/lib/features/` donde falte; 403 no debe cerrar sesión.
- [X] T016 [US2] Ajustar estados de error, reintento y contexto efímero no sensible en los ViewModels afectados bajo `mobile/lib/features/`; no reintentar automáticamente ninguna mutación cuyo resultado sea incierto.
- [ ] T017 [US2] Ejecutar la matriz manual de fallas definida en `specs/004-cierre-entrega-movil/quickstart.md` en el dispositivo Android acordado y documentar resultados en `docs/evidencia/sprint-4-movil/errores-y-sesion.md`.

**Punto de control**: cada error debe distinguirse sin detalles técnicos; la sesión solo se termina cuando corresponde y no se duplican escrituras.

---

## Fase 5: Historia 3 — Completar tareas con fluidez y accesibilidad (Prioridad: P2)

**Objetivo**: mantener búsqueda, escáner, ficha y listas utilizables en dispositivos de capacidades diversas.

**Prueba independiente**: realizar 20 búsquedas/aperturas en Android representativo, probar código conocido/desconocido, imagen lenta/fallida, texto ampliado y reducción de movimiento.

### Pruebas para la Historia 3

- [X] T018 [P] [US3] Añadir pruebas de widget para imagen cargando/fallida y para escalado de texto en los widgets de `mobile/lib/shared/` y `mobile/lib/features/ficha_prenda/`, ubicándolas en `mobile/test/shared/` y `mobile/test/features/ficha_prenda/`.
- [X] T019 [P] [US3] Añadir o completar pruebas de los estados de búsqueda/escáner ante código desconocido, permiso de cámara denegado y listas extensas en `mobile/test/features/busqueda/` y `mobile/test/features/escaner/`.

### Implementación para la Historia 3

- [X] T020 [US3] Corregir hallazgos de desbordamiento o pérdida de legibilidad con tamaño de texto ampliado en `mobile/lib/features/busqueda/`, `mobile/lib/features/ficha_prenda/` y `mobile/lib/features/escaner/`, manteniendo los patrones accesibles existentes.
- [X] T021 [US3] Corregir fallos de fluidez o estados visuales de carga/error de imagen en `mobile/lib/shared/prenda_image.dart` y las pantallas afectadas, sin añadir caché ni dependencias salvo justificación aprobada.
- [ ] T022 [US3] En Wi-Fi estable y Android representativo identificado, medir 20 operaciones de búsqueda/apertura; verificar que al menos 19 muestran contenido utilizable o error recuperable en 5 segundos o menos y que la interfaz sigue interactiva. Guardar dispositivo, red y tiempos en `docs/evidencia/sprint-4-movil/rendimiento-accesibilidad.md`.

**Punto de control**: imágenes fallidas no bloquean la ficha; texto ampliado y preferencia de reducir movimiento se respetan.

---

## Fase 6: Historia 4 — Consultar existencias bajas desde la ficha (Prioridad: P2)

**Objetivo**: señalar existencias bajas con texto e ícono según el umbral, sin depender solo del color.

**Prueba independiente**: abrir fichas con cantidad por encima, exactamente en y por debajo del umbral, además de cero; confirmar señal y etiqueta esperadas.

### Pruebas para la Historia 4

- [X] T023 [P] [US4] Añadir pruebas de clasificación en `mobile/test/data/stock_item_test.dart` para cero, cantidad positiva igual al umbral, por debajo y por encima; añadir prueba de widget de etiqueta/semántica en `mobile/test/shared/stock_badge_test.dart`.
- [X] T024 [US4] Verificar con respuesta real del servicio que `umbral_alerta` se mapea correctamente y registrar si se usa el fallback existente de 2 en `docs/evidencia/sprint-4-movil/stock-bajo.md`.

### Implementación para la Historia 4

- [X] T025 [US4] Corregir, si T024 encuentra discrepancia, el mapeo de `Prenda.alertThreshold` desde `umbral_alerta` y su fallback en `mobile/lib/data/dto/prenda_dto.dart` y `mobile/lib/data/models/prenda.dart`; la clasificación usa `StockItem.quantity` conforme a `data-model.md` y no establece una regla distinta de la informada por el sistema.
- [X] T026 [US4] Integrar o ajustar `StockBadge` en la ficha y matriz de existencias en `mobile/lib/features/ficha_prenda/ficha_view.dart`, `mobile/lib/features/ficha_prenda/matriz_existencias.dart` y `mobile/lib/shared/stock_badge.dart`, mostrando señal textual/semántica solo cuando corresponda.

**Punto de control**: cantidad cero muestra “Agotado”; cantidad positiva igual o menor al umbral muestra señal de stock bajo; superior al umbral no la muestra.

---

## Fase 7: Historia 5 — Aprender a usar e instalar la app (Prioridad: P1)

**Objetivo**: proporcionar ayuda breve y versión dentro de la app, y entregar un APK Android de depuración de forma directa con instrucciones claras.

**Prueba independiente**: una persona no participante consulta la ayuda para completar búsqueda, escaneo, venta y solicitud de traspaso; sigue las instrucciones, instala y abre el APK en un Android compatible y registra aceptación o hallazgos.

### Pruebas para la Historia 5

- [X] T027 [P] [US5] Añadir pruebas de widget para los cuatro temas de ayuda y la versión instalada en `mobile/test/features/ayuda/ayuda_view_test.dart`.
- [ ] T028 [US5] Verificar en dispositivos Android acordados que el APK instalado muestra la versión, usa el sistema real, se conecta a la IP local y completa el arranque/login; registrar versión, build y hash sin datos sensibles en `docs/evidencia/sprint-4-movil/entrega-android.md`. *(Primera ronda registrada el 7 de diciembre en `entrega-android.md`: instalación y login real pasan; falta la ronda con la IP definitiva y la dueña.)*
- [ ] T029 [US5] Realizar cinco intentos independientes del recorrido principal, uno por cada persona de prueba no participante; verificar que al menos cuatro se completan sin ayuda. La dueña revisa el flujo y registra aceptación o hallazgos en `docs/evidencia/sprint-4-movil/aceptacion-duena.md`. *(No se realiza: la entrega es solo local, sin personas de prueba ni aceptación de la dueña. 8 de diciembre.)*

### Implementación para la Historia 5

- [X] T030 [US5] Crear la feature de ayuda con View y `AyudaViewModel` (`ChangeNotifier`) en `mobile/lib/features/ayuda/`, registrar el ViewModel mediante `get_it` en `mobile/lib/core/di/service_locator.dart`, y cubrir búsqueda, escaneo, descuento, solicitud de traspaso y versión. Obtener la versión de `String.fromEnvironment('APP_VERSION')`, con el mismo valor que `--build-name` y sin añadir dependencias.
- [X] T031 [US5] Añadir acceso a Ayuda desde la navegación existente en `mobile/lib/features/home/` y registrar/integrar la ruta mediante el mecanismo de navegación existente en `mobile/lib/`.
- [x] T032 [US5] Confirmar que `mobile/android/app/src/debug/AndroidManifest.xml` mantiene `usesCleartextTraffic` y que el APK de depuración se conecta por HTTP a la IP local; no cambiar la firma ni crear keystore. *(Manifiesto verificado el 6 de diciembre: `usesCleartextTraffic` sigue en `src/debug`. Falta la conexión HTTP real a la IP local, que se comprueba en T034.)* *(Manifiesto verificado el 6 de diciembre; el 8 de diciembre el APK de depuración se conectó por HTTP a la IP local y completó el inicio de sesión.)*
- [x] T033 [US5] Actualizar `mobile/README.md` con pasos de compilación de depuración usando `APP_VERSION` igual a `--build-name`, `USE_MOCK=false` y las URL `http://<IP>`; documentar iPhone como pendiente de Mac y la entrega directa del APK.
- [x] T034 [US5] Compilar el APK de depuración, verificar versión, hash, instalación y arranque; entregarlo de forma directa. Registrar en `docs/evidencia/sprint-4-movil/entrega-android.md` versión, hash, instrucciones y la IP/puertos usados (dato no secreto), nunca contraseñas ni tokens. *(APK final del 8 de diciembre con hash y verificación en `docs/evidencia/sprint-4-movil/entrega-android.md`.)*

**Punto de control**: T034 está bloqueada hasta completar T002 y T003. No entregar un build demo ni uno que apunte a otra dirección.

---

## Fase 8: Regresión y cierre

**Propósito**: demostrar que los sprints anteriores siguen funcionando y consolidar evidencia de aceptación.

- [x] T035 [P] Ejecutar la regresión de login, búsqueda, escáner, ficha, venta, traspaso y avisos en `mobile/`; adjuntar resumen de `flutter analyze` y `flutter test` a `docs/evidencia/sprint-4-movil/regresion.md`.
- [ ] T036 Verificar que una modificación confirmada del mismo inventario se ve desde otra sesión con permiso sobre la sucursal afectada, y que dos ventas concurrentes de la última pieza sobre ese mismo inventario no dejan existencia negativa. Registrar el resultado del sistema y ambos clientes en `docs/evidencia/sprint-4-movil/concurrencia-inventario.md`; si no puede probarse, dejarlo bloqueado, sin simular aprobación.
- [ ] T037 [P] Completar la matriz de criterios SC-001–SC-009, incluidos los tiempos de 20 operaciones y los cinco intentos de usabilidad, los dispositivos cubiertos, límites conocidos y pendiente iPhone en `docs/evidencia/sprint-4-movil/cierre.md`.
- [ ] T038 Ejecutar de principio a fin `specs/004-cierre-entrega-movil/quickstart.md`, actualizar la documentación que diverja y confirmar que no se incorporaron secretos, cuentas personales ni URL con credenciales al repositorio.
- [X] T039 [P] Añadir pruebas para estados de carga, contenido vacío, contenido disponible y error en las pantallas que consultan información; verificar ViewModels/widgets afectados en `mobile/test/features/` y registrar cualquier excepción de flujo en `docs/evidencia/sprint-4-movil/estados-pantalla.md`.
- [x] T040 [P] Si Firebase y el envío push están disponibles, verificar recepción y apertura de una notificación push en Android; si no, documentar el bloqueo y comprobar que avisos internos siguen funcionando. Registrar el resultado en `docs/evidencia/sprint-4-movil/push.md` sin tokens ni datos sensibles.
- [X] T041 [P] Añadir prueba unitaria de `AyudaViewModel` sin interfaz en `mobile/test/features/ayuda/ayuda_view_model_test.dart`; comprobar contenido de ayuda y versión configurada.

---

## Dependencias y orden de ejecución

### Dependencias entre fases

- Preparación (T001–T003): inmediata; T002 y T003 dependen de otros responsables, pero el trabajo local no debe entregar el APK mientras estén pendientes.
- Base compartida (T004–T007): depende de la línea base; habilita validaciones coherentes para las historias.
- Historias 1 y 2: dependen de la base compartida y pueden investigarse en paralelo; la aceptación real de US1 requiere T002.
- La aceptación/regresión de traspasos y avisos requiere primero integrar en `develop` la implementación aprobada del Sprint 3; Sprint 4 no sustituye esa integración.
- Historias 3 y 4: dependen de la base compartida y pueden avanzar en paralelo con US1/US2 sobre archivos diferentes.
- Historia 5: la ayuda puede desarrollarse tras la base; la compilación y entrega dependen de T002, T003 y de completar las correcciones bloqueantes de las historias previas.
- Regresión/cierre (T035–T041): después de las historias objetivo; T039 depende de las pantallas que valida y T041 de T030. El cierre del release exige registrar cualquier bloqueo en lugar de marcarlo aprobado.

### Oportunidades de paralelización

- T002 y T003 pueden realizarse en paralelo con la preparación documental.
- T008 y la prueba manual de permisos/refresco pueden repartirse una vez disponibles las cuentas/servicios.
- T013 y T014 tocan suites distintas y pueden prepararse en paralelo.
- T018/T019 y T023 pueden desarrollarse en paralelo; los cambios de UI de US3 y US4 deben coordinarse si coinciden en la ficha.
- T027 puede avanzar en paralelo con validaciones de la app existente.
- T039 y T040 pueden ejecutarse en paralelo con la regresión, coordinando el acceso al entorno real y a Firebase cuando corresponda.
- T041 depende de T030 y puede avanzar en paralelo con pruebas de otras historias una vez disponible el ViewModel.

## Estrategia de entrega

1. Establecer línea base y resolver la base compartida sin alterar los mocks de pruebas.
2. Validar primero US1 como MVP real; documentar bloqueo externo si falta la IP estable, el firewall o el emisor del token.
3. Completar recuperación de errores y después los ajustes de fluidez, accesibilidad y stock bajo.
4. Construir ayuda; habilitar la entrega únicamente con el sistema local verificado y la aceptación completada.
5. Ejecutar regresión completa y registrar la aceptación de la dueña o hallazgos abiertos.
