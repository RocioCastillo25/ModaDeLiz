# Bitácora — Sprint 3 (app móvil CheckLizz)

**Integrante:** 3 — Frontend móvil y escaneo (Flutter)
**Sprint:** 3, "Logística de traspasos" (30 de noviembre al 5 de diciembre de 2026)
**Fecha de esta entrada:** 3 de diciembre de 2026 (avance de la parte principal)
**Rama:** `feature/mobile-traspasos-notificaciones` ([PR #66](https://github.com/RocioCastillo25/ModaDeLiz/pull/66), **listo para revisión** desde el 3 de diciembre, a la espera de la aprobación de otra persona)
**Evidencia en el repositorio:** `docs/evidencia/sprint-3/` (esta bitácora y las capturas)

## Resumen

La app móvil ya permite **solicitar traspasos desde la ficha de una prenda, consultar mis solicitudes con su detalle, recibir avisos dentro de la app con indicador de no leídos, y (para el gerente) ver los traspasos de su sucursal en solo lectura**. Todo está probado en un teléfono Android con datos de ejemplo. Hay **395 pruebas automáticas en verde** (249 al cerrar el Sprint 2) y el análisis no marca avisos.

Quedan pendientes lo que depende de otras personas: la prueba contra Keycloak y la API reales, y las notificaciones push (necesitan el servidor y un proyecto de mensajería). Los avisos dentro de la app funcionan sin ellos.

## 1. Objetivo del sprint

Que un empleado solicite un traspaso, vea su estado y reciba aviso cuando cambie, y que el gerente consulte los traspasos de su sucursal. El cambio de estado (aprobar, rechazar, enviar y recibir) lo hace la web, no la app.

## 2. Decisiones de la aclaración

- El gerente **solo ve** los traspasos de su sucursal en la app.
- Avisos dentro de la app **y también push** (el push queda como fase aparte).
- Una solicitud lleva **una prenda, un origen y de 1 a 50 líneas** de talla y color sin repetir.
- El contrato no entrega motivo de rechazo ni historial de estados: el detalle muestra el estado actual y las fechas.

## 3. Avance

**52 de 57 tareas completadas.**

| Fase | Estado |
|---|---|
| Preparación y fundamentos (modelos, servicios, repositorios real y simulado) | Hecha |
| Solicitar traspaso desde la ficha | Hecha |
| Mis solicitudes y detalle | Hecha |
| Avisos dentro de la app | Hecha |
| Traspasos de mi sucursal (gerente, solo lectura) | Hecha |
| Pulido: análisis, pruebas, revisión de reglas, APK y capturas | Hecha (falta prueba real) |
| Prueba contra la API y Keycloak reales | Hecha el 2026-12-04 con el stack de `develop` en Docker y un teléfono (capturas 11 a 14) |
| Push: lógica de la app (explicación previa, permiso, registro y baja del teléfono, abrir el detalle al tocar la notificación; sin Firebase por defecto) | Hecha (T051 a T055) |
| Push: Firebase y envío real | Pendiente (T056 y T057, bloqueadas por los Integrantes 1 y 2) |

## 4. Evidencia en el teléfono (datos de ejemplo)

Las capturas se recortaron para no mostrar la barra de estado del teléfono.

| Captura | Qué demuestra |
|---|---|
| `01-pantalla-principal-campana.png` | Campana con el número de avisos sin leer y acceso a "Mis solicitudes" |
| `02-centro-de-avisos.png` | Avisos con los no leídos marcados con texto ("Nuevo") e ícono, además del color |
| `03-detalle-traspaso-rechazado.png` | Detalle de un traspaso rechazado (estado con texto e ícono, sin acciones) |
| `04-mis-solicitudes.png` | Solo las solicitudes del usuario, con filtro por estado y los 5 estados distinguibles |
| `05-solicitud-elegir-origen.png` | Hoja de solicitud: se elige la sucursal de origen; el destino es la del usuario |
| `06-solicitud-aviso-cantidad.png` | Aviso "Solo hay 8 piezas." al pedir más de la existencia visible (no bloquea; decide la API) |
| `07-solicitud-confirmar.png` | Confirmación con prenda, talla, color, cantidad, origen y destino |
| `08-solicitud-enviada.png` | Solicitud enviada, con su número y estado "Solicitado" |
| `09-gerente-traspasos-sucursal.png` | El gerente ve los traspasos donde su sucursal es origen o destino |
| `10-gerente-detalle-solo-lectura.png` | Detalle sin botones de acción y con la leyenda de que se hacen en la web |

## 5. Pruebas

- **395 pruebas automáticas en verde**, `flutter analyze` sin avisos y **88,1 % de cobertura de líneas** (resultados en `pruebas-flutter.txt`, `analisis-flutter.txt` y `cobertura-resumen.txt`).
- Pruebas de los ViewModels sin interfaz y con repositorios simulados (solicitud, lista, detalle y avisos, incluido el temporizador de 30 segundos con tiempo simulado).
- Pruebas de recorrido: solicitar con dos líneas, ver el detalle, filtrar mis solicitudes, centro de avisos, vista del gerente y que el empleado no vea el acceso del gerente.
- Pruebas del push con un servicio falso: el permiso solo se pide tras la explicación, un 404 del servidor no muestra error, la baja al cerrar sesión y abrir el detalle al tocar la notificación.
- Revisión de reglas: las pantallas del sprint no importan `dio` ni servicios, no usan colores sueltos, no muestran precios ni mensajes técnicos, y no se agregaron animaciones.

## 6. Hallazgos de la prueba en el teléfono

- Un traspaso rechazado mostraba "Aprobó" junto al nombre de quien lo resolvió. **Corregido:** ahora dice "Rechazó" cuando el estado es rechazado (con prueba).
- En modo de prueba, los avisos de ejemplo son los mismos para cualquier usuario (el gerente ve el indicador del empleado). Es una limitación de los datos simulados; con la API real cada usuario recibe los suyos.

## 7. Pendientes y riesgos

| Pendiente | Responsable | Nota |
|---|---|---|
| Prueba contra Keycloak y la API reales | Integrante 3 | Hecha: `usuario_solicita` coincide con `GET /me`, el 409 trae el mensaje con la existencia y el `id` de los avisos llega como texto (corregido) |
| Push: soporte del servidor (`POST /dispositivos`, `DELETE /dispositivos/{token}` y envío) | Integrante 1 | Propuesta en `specs/003-traspasos-notificaciones/contracts/push-dispositivos-propuesta.md` |
| Push: proyecto de mensajería y archivo `google-services.json` (no se sube al repositorio) | Integrante 2 | Sin esto, la app sigue con los avisos dentro de ella |
| APK para la dueña | Integrante 3 | Generado y probado en el teléfono con datos de ejemplo (anterior a la corrección de "Rechazó"); falta generar el APK final apuntando a la API real |
| Aprobación del PR #66 y etiqueta `v0.3.0` | Integrante 4 u otra persona del equipo | El PR ya está listo para revisión; falta que alguien lo apruebe y lo fusione |
| Etiqueta `v0.2.0` del Sprint 2 | Integrante 4 | Sigue pendiente |
