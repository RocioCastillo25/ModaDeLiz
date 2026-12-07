# Bitácora del proyecto · CheckLizz

Registro del avance por sprint: qué se hizo, quién lo hizo, en qué Pull Request quedó y qué falta. Las bitácoras detalladas están en `docs/evidencia/`: de la app móvil en `sprint-1/bitacora-sprint-1.md` y `sprint-2/bitacora-sprint-2.md`, y de la web en `sprint-3/web/bitacora-web-sprint-3.md` y `sprint-4/web/bitacora-web-sprint-4.md`.

| | |
|---|---|
| Última actualización | 4 de diciembre de 2026 |
| Responsable de la bitácora | Integrante 4 (RocioCastillo25) |
| Tablero | GitHub Projects: *CheckModaLiz* y *CheckLizz · Sprint 1* |
| Entrega final | 11 de diciembre de 2026 |

## Equipo

| Integrante | Usuario | Responsabilidad |
|---|---|---|
| 1 | kar5788-S | API REST y base de datos |
| 2 | Less-Riv | Keycloak, Docker e infraestructura |
| 3 | MonicaItzel25 | App móvil (Flutter) |
| 4 | RocioCastillo25 | Página web, repositorio, proceso y documentación |

## Resumen

| Sprint | Fechas | Meta | Estado |
|---|---|---|---|
| 0 | 6 al 15 de nov | Levantamiento de requerimientos y decisiones de arquitectura | ✅ Terminado |
| 1 | 16 al 21 de nov | Fundamentos e inventario base | ✅ Terminado · versión `v0.1.0` publicada |
| 2 | 23 al 28 de nov | Movilidad y ventas | ✅ Terminado |
| 3 | 30 de nov al 5 de dic | Logística de traspasos | 🟡 Web terminada; app en revisión (PR #66, #67) |
| 4 | 7 al 10 de dic | Reportes, auditoría y entrega | 🟡 Web adelantada; faltan pruebas con Docker, manual, presentación y `v1.0.0` |

---

## Sprint 0 · Análisis y diseño (6 al 15 de noviembre)

| Fecha | Actividad | Resultado |
|---|---|---|
| 6 nov | Entrevista de levantamiento con personal de las tiendas (formulario de 19 preguntas, 5 respuestas) | Problemas principales: descuadre del inventario (3 de 5) y tiempo perdido coordinándose por chat (2 de 5) |
| 13 nov | Documentos *Arquitectura y patrones de diseño* y *Control de versiones con Gitflow* | Arquitectura cliente-servidor en capas, MVVM en móvil, GitFlow |
| 13 nov | Estructura inicial del repositorio y reglas de protección (*rulesets*) de `main` y `develop` | PR obligatorio con 1 aprobación, sin *force push* |

## Sprint 1 · Fundamentos e inventario base (16 al 21 de noviembre)

| Fecha | Actividad | Quién | PR |
|---|---|---|---|
| 20 nov | Esquema de base de datos, datos semilla de las 5 sucursales y modelo relacional | kar5788-S | #2 |
| 20 nov | API Express con JWT de Keycloak, roles, inventario y ventas; contrato `openapi.yaml` | kar5788-S | #3 |
| 20 nov | Reestructuración del repositorio, plantillas de PR e issues | RocioCastillo25 | #4 |
| 20 nov | App móvil: estructura MVVM e inicio de sesión | MonicaItzel25 | #1 |
| 20 nov | App móvil: inicio de sesión con Keycloak y la API real | MonicaItzel25 | #5 |
| 21 nov | `docker-compose.yml`, realm de Keycloak y `.env.example` | Less-Riv | #6 |
| 21 nov | Prueba del flujo de Pull Request | RocioCastillo25 | #7 |
| 21 nov | Tablero *CheckLizz · Sprint 1* con 18 tareas y reporte de avance | RocioCastillo25 | — |

**Cierre:** la base quedó integrada en `develop`. La app móvil terminó 65 de 68 tareas, con 96 pruebas automáticas y el APK probado en un teléfono Android.

**Problemas y cómo se resolvieron:**

- El contrato de la API llegó distinto del provisional: la app se adaptó en una rama nueva (PR #5).
- Nombres de roles distintos entre Keycloak, API y app: se unificaron en `administrador`, `gerente` y `empleado` (decisión D1, issue #11).

## Sprint 2 · Movilidad y ventas (23 al 28 de noviembre)

| Fecha | Actividad | Quién | PR |
|---|---|---|---|
| 23–25 nov | Contrato de traspasos, notificaciones, reportes y foto de prendas | kar5788-S | #29 |
| 25 nov | API: solicitud y consulta de traspasos | kar5788-S | #30 |
| 25 nov | API: reportes de existencias, más vendido y stock bajo en PDF y Excel | kar5788-S | #32 |
| 25 nov | README: se quitó «asistencia de empleados» (fuera de alcance) y se describieron los componentes | RocioCastillo25 | #31 |
| 25 nov | Tablero: una issue por tarea de la web y la documentación (#33 a #37) | RocioCastillo25 | — |
| 25 nov | **Web:** lista de prendas y existencias por sucursal, con filtro de stock bajo | RocioCastillo25 | #38 |
| 25 nov | **Web:** formulario de alta y edición de prendas | RocioCastillo25 | #39, #40 |
| 25 nov | **Web:** carga inicial de inventario por filas y por CSV, en modos *Sumar* y *Reemplazar* | RocioCastillo25 | #41, #42 |
| 25 nov | Documento técnico final: arquitectura, SOLID, patrones, GitFlow y Docker | RocioCastillo25 | #43 |
| 27 nov | API: foto de prendas y respaldo diario de la base (RNF-08) | kar5788-S | #45 |
| 27 nov | App: búsqueda con filtros, ficha con existencias y renovación de sesión | MonicaItzel25 | #46 |
| 27 nov | Pruebas de aceptación por requerimiento, 19 pruebas automáticas de la web y esta bitácora | RocioCastillo25 | #47 |
| 28 nov | App: venta por pieza, escáner de códigos con la cámara y navegación | MonicaItzel25 | #49 |
| 28 nov | Versión `v0.1.0` en `main` | RocioCastillo25 | #48 |

**Pruebas al 27 de noviembre:** web 19 de 19; API 53 pasan y 62 esperan la base de datos; app 191 de 191 (cobertura 85,2 %). Detalle en `docs/pruebas-aceptacion.md`.

**Problemas y cómo se resolvieron:**

- La API solo permite *fijar* la existencia (`PUT /inventario`). Para sumar en la carga inicial, la web lee la existencia y envía el total. Quedó documentado que no es atómico y se propuso `POST /inventario/entradas` (documento técnico, sección 10).
- Se abrieron PRs duplicados de la misma rama (#39/#40, #41/#42, #44 cerrado). Acuerdo: revisar `gh pr list` antes de abrir uno nuevo.
- La documentación decía que la lógica de la web estaba «probada aparte» sin pruebas reales: se agregaron en `web/test/`.

**Cierre:** la app terminó el sprint con 249 pruebas automáticas (cobertura 86,4 %): búsqueda, ficha, escáner con la cámara y venta por pieza, probados en un teléfono Android. La versión `v0.1.0` se fusionó a `main` (PR #48); la etiqueta y el release se publicaron el 2 de diciembre y `main` regresó a `develop` en el PR #64 (issue #21 cerrado).

## Sprint 3 · Logística de traspasos (30 de noviembre al 5 de diciembre)

| Fecha | Actividad | Quién | PR |
|---|---|---|---|
| 25 nov | API: solicitud, consulta y cambio de estado de traspasos, y notificaciones (adelantado) | kar5788-S | #29, #30 |
| 30 nov | Web en `docker compose` y arreglo del inicio de sesión con Keycloak | Less-Riv | #50 |
| 30 nov | Dev Container con Node 22, Docker y extensiones de VS Code | Less-Riv | #51 |
| 30 nov | **Web:** menú de navegación según el rol | Less-Riv | #52 |
| 2 dic | **Web:** foto de la prenda como imagen y diseño del catálogo y existencias | RocioCastillo25 | #53 |
| 2 dic | **Web:** mesa de control de traspasos (aprobar, rechazar, enviar, recibir) | kar5788-S | #54 |
| 2 dic | Fotos en la app y búsqueda de talla sin distinguir mayúsculas | kar5788-S | #55 |
| 2 dic | **Web:** menú lateral por secciones con contador de traspasos | RocioCastillo25 | #57 |
| 3 dic | **Web:** campana de avisos de traspasos | RocioCastillo25 | #59 |
| 3 dic | Restos de un conflicto del PR #59 que impedían compilar | kar5788-S | #65 |
| 4 dic | App: traspasos y avisos en el teléfono | MonicaItzel25 | #66 (fusionado el 6 dic) |
| 4 dic | API: registro de teléfonos y avisos push de traspasos | kar5788-S | #67 (fusionado el 4 dic) |

**Problemas y cómo se resolvieron:**

- Varios PRs de la web dependían unos de otros (#56 a #62). Se integraron primero en una rama local para resolver los conflictos y luego se fusionaron en orden, actualizando cada uno con `develop`.
- La regla de `develop` descarta la aprobación cuando cambia el PR y pide otra si hay cambios sin autor claro: hubo que pedir una segunda revisión en #56.
- Al fusionar #59 quedaron marcas de conflicto en el código y la web dejó de compilar; se corrigió en #65. Acuerdo: correr `npm run build` antes de aprobar un PR que resolvió conflictos.
- El contador de traspasos del menú no bajaba al actuar desde el detalle; se corrigió en #57.

**Cierre del sprint:** #67 se fusionó el 4 de diciembre y #66 el 6 de diciembre. El flujo de traspasos con la API real se probó el 4 de diciembre (P-04). Etiqueta `v0.3.0` el 6 de diciembre.

## Sprint 4 · Reportes, auditoría y entrega (7 al 10 de diciembre)

Las funciones de la web de este sprint se adelantaron y ya están en `develop`.

| Fecha | Actividad | Quién | PR |
|---|---|---|---|
| 25–27 nov | API: reportes en PDF y Excel y respaldo diario (adelantado) | kar5788-S | #32, #45 |
| 2 dic | **Web:** reportes de existencias, más vendidos y stock bajo, con alerta de stock bajo | kar5788-S | #56 |
| 3 dic | **Web:** gestión de usuarios para la administradora | RocioCastillo25 | #58 |
| 3 dic | **Web:** filtros que se conservan, temporadas con acentos y «Volver» según el origen | RocioCastillo25 | #60 |
| 3 dic | **Web:** historial de movimientos de cada existencia (auditoría) | RocioCastillo25 | #61 |
| 3 dic | **Web:** página de inicio y README de la web | RocioCastillo25 | #62 |
| 3 dic | Bitácoras y capturas de la web de los sprints 3 y 4 | RocioCastillo25 | #63 |
| 3 dic | Pruebas de integración con Docker: automáticas, carga, permisos y respaldo restaurado | kar5788-S | #69 |
| 4 dic | Pruebas de aceptación, esta bitácora, documento técnico y manual de uso actualizados para la `v1.0.0` | RocioCastillo25 | #68 |
| 4 dic | Pruebas con el sistema completo: venta simultánea, traspaso con avisos, reportes, alta con foto y CSV, y gerente creado en la web | RocioCastillo25 | #68 |
| 4 dic | **Web:** barra de la carga inicial más compacta | RocioCastillo25 | #68 |
| 4 dic | **API:** historial limitado a la sucursal del gerente y alerta de stock bajo corregida | kar5788-S | #70 |
| 4 dic | **API:** `POST /inventario/entradas` para sumar sin perder ventas simultáneas | kar5788-S | #71 |
| 4 dic | Decisión del equipo: la entrega es **local** (Docker Compose en la computadora de la tienda); se quitan dominio y Cloudflare Tunnel de los pendientes | Equipo | #68 |
| 6 dic | Decisión del equipo: la entrega móvil usa **solo avisos dentro de la app**; el push con Firebase queda pendiente (el servidor ya está listo) y se activa si el profe lo pide | Equipo | — |
| 6 dic | **App:** plan de cierre del Sprint 4 | MonicaItzel25 | #72 |
| 6 dic | **App:** validación de la configuración de entrega, señal de «Stock bajo», pantalla de Ayuda y aviso cuando no se sabe si una venta o traspaso se registró | MonicaItzel25 | #73 |
| 6 dic | Etiquetas y releases `v0.2.0` (cierre del Sprint 2, #49) y `v0.3.0` (cierre del Sprint 3, #66) | RocioCastillo25 | — |

**Pruebas al 4 de diciembre:** web 112 de 112 y compila; API 120 de 120 con base de datos; app 253 de 253. Sistema completo: P-01 a P-06 y P-08 cumplen; P-00 y P-07 parciales. Detalle en `docs/pruebas-aceptacion.md`.

**Pruebas al 6 de diciembre:** web 120 de 120; app 450 en verde según el PR #73.

**Por hacer:**

- Prueba en Chrome, Edge y Firefox con cada rol (`docs/pruebas-aceptacion.md`, sección 6); P-00 desde cero y P-07 en un teléfono.
- Traspasos y avisos de la app con la API real (MOV-05).
- App en la tienda: la versión *release* de Android no permite HTTP; instalar la de depuración o habilitar HTTP hacia la IP local.
- Presentación final y demostración con firma de la dueña.
- Versión `v1.0.0`: PR `develop` → `main`, CHANGELOG, etiqueta y APK; cerrar el issue #20.
