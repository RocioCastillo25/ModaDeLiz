# Bitácora — Sprint 3 (página web CheckLizz)

**Integrante:** 4 — Página web, repositorio y documentación
**Sprint:** 3, "Logística de traspasos" (30 de noviembre al 5 de diciembre de 2026)
**Fecha de esta entrada:** 2 de diciembre de 2026
**Evidencia en el repositorio:** `docs/evidencia/sprint-3/web/` (esta bitácora y capturas). Los resultados de pruebas de la web con todo integrado están en `docs/evidencia/sprint-4/web/`.

## Resumen

En el Sprint 3 la web **cierra el flujo de traspasos** que empieza en la app móvil. El empleado solicita piezas desde la app. Desde la web, la administradora y los gerentes las **aprueban o rechazan, las marcan en camino y las reciben**. Al recibir, el inventario se mueve de una sucursal a otra.

La web también **avisa** de cada cambio con una campana de notificaciones. Además, la navegación se reorganizó en un **menú lateral por secciones** que muestra cuántos traspasos esperan tu acción.

La mesa de control de traspasos (PR #54) y el arreglo de fotos y búsqueda por talla (PR #55) ya están en `develop`. El menú lateral (#57) y la campana de avisos (#59) esperan revisión. Todo se probó junto en una rama local de integración: **112 pruebas automáticas en verde** y compilación correcta. Falta probarlo con la API real (Docker).

## 1. Objetivo del sprint (web)

Que la administradora y los gerentes atiendan desde la web las solicitudes de traspaso: aprobar o rechazar, enviar y recibir, cada quien según su rol y su sucursal. También, que se enteren de los cambios sin tener que revisar la lista.

## 2. Actividades

| Fecha | Actividad | Resultado |
|---|---|---|
| 2 dic | Revisión de la interfaz de la web frente a lo que piden los sprints 3 y 4 | Lista de problemas de organización y de funciones faltantes (traspasos, avisos, reportes, usuarios, historial) |
| 2 dic | **Menú lateral** agrupado (Inventario, Operación, Administración) con contador de traspasos pendientes | [PR #57](https://github.com/RocioCastillo25/ModaDeLiz/pull/57), construido encima de la mesa de control |
| 2 dic | Revisión de la **mesa de control de traspasos** de kar5788-S: se integra sin conflictos y pasan las pruebas | [PR #54](https://github.com/RocioCastillo25/ModaDeLiz/pull/54) aprobado y fusionado en `develop` |
| 2 dic | Revisión del **arreglo de fotos y búsqueda de talla** de kar5788-S | [PR #55](https://github.com/RocioCastillo25/ModaDeLiz/pull/55) aprobado y fusionado en `develop` |
| 2 dic | **Campana de avisos**: contador de no leídos, lista, "solo sin leer", "marcar todas" y enlace al traspaso | [PR #59](https://github.com/RocioCastillo25/ModaDeLiz/pull/59) |
| 2 dic | Actualización de #57, #58 y #59 con `develop` (traspasos ya integrados) y resolución de conflictos | Los tres sin conflictos con `develop` |
| 2 dic | Rama local con todos los PRs de la web juntos, pruebas y capturas | 112 pruebas en verde; 5 capturas de este sprint |
| 2 dic | Corrección del contador del menú: el detalle del traspaso avisa al menú después de cada cambio | Commit en el PR #57; probado: el número baja al rechazar sin cambiar de pantalla |

## 3. Qué hace la web en este sprint

- **Traspasos** (`/traspasos`, `/traspasos/:id`): lista con filtros por estado y sucursal, y detalle con los botones que corresponden a quien inició sesión.
  - Aprobar o rechazar: gerente del origen o del destino, o administradora. Nunca quien hizo la solicitud.
  - Marcar en camino: el origen.
  - Marcar recibido: el destino.
  - Rechazar y recibir piden confirmación. Al recibir, se mueven las piezas.
- **Avisos** (campana en la barra superior): número de avisos sin leer, que se consulta cada minuto, al cambiar de pantalla y al volver a la pestaña. Cada aviso lleva a su traspaso y se marca como leído.
- **Menú lateral**: secciones Inventario, Operación y Administración. "Traspasos" muestra cuántos esperan tu acción.

## 4. Pruebas

| Verificación | Resultado |
|---|---|
| `npm test` con todos los PRs de la web integrados | **112 pruebas aprobadas, 0 fallidas** (ver `docs/evidencia/sprint-4/web/pruebas-web.txt`) |
| Pruebas de traspasos | Acciones por rol y sucursal, resumen, cambio de estado con PATCH y flujo completo en el modo demo |
| Pruebas de avisos | Formato, orden, "solo sin leer", marcar uno o todos, y que un aviso ajeno responde 404 |
| `npm run build` | Correcto |
| Prueba manual (modo demo, gerente de Huauchinango) | Lista de traspasos, detalle, confirmar y recibir el #3; avisos en la campana (ver capturas) |
| Prueba con la API real y Keycloak | **Pendiente:** Docker no está instalado en la computadora de desarrollo |

## 5. Evidencia (capturas, modo demo)

| Archivo | Qué muestra |
|---|---|
| `01-traspasos-lista-gerente.jpg` | Lista de traspasos del gerente: "Te toca a ti" en los que esperan su acción |
| `02-traspaso-en-camino.jpg` | Detalle del traspaso #3 en camino hacia Huauchinango, con el botón "Marcar recibido" |
| `03-traspaso-confirmar-recibido.jpg` | Confirmación antes de recibir (las piezas se restan del origen y se suman al destino) |
| `04-traspaso-recibido.jpg` | Traspaso recibido y mensaje de confirmación |
| `05-avisos-campana.jpg` | Campana de avisos abierta, con avisos sin leer y leídos |

El movimiento de inventario que genera recibir el traspaso se ve en el historial: `docs/evidencia/sprint-4/web/05-historial-traspaso-recibido.jpg`.

## 6. Pendientes y hallazgos

- **Revisión de PRs:** #57 y #59 esperan la aprobación de otra persona del equipo.
- **Contador del menú (corregido en #57):** al probar todo junto, el número del menú no cambiaba después de aprobar o recibir en el detalle de un traspaso hasta cambiar de pantalla. Ahora el detalle avisa al menú en cuanto cambia el estado.
- **API real:** falta probar el flujo con Docker, Keycloak y la base de datos.
