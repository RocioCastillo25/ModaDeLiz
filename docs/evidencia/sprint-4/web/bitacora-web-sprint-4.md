# Bitácora — Sprint 4 (página web CheckLizz)

**Integrante:** 4 — Página web, repositorio y documentación
**Sprint:** 4, "Reportes, auditoría y entrega" (7 al 10 de diciembre de 2026)
**Fecha de esta entrada:** 2 de diciembre de 2026 (avance adelantado)
**Evidencia en el repositorio:** `docs/evidencia/sprint-4/web/` (esta bitácora, resultados de pruebas, compilación y capturas)

## Resumen

Las funciones de la web del Sprint 4 **están hechas y probadas en modo demo**, antes del inicio formal del sprint:

- **Reportes** con descarga en PDF y Excel, y alerta de stock bajo. Los hizo kar5788-S.
- **Gestión de usuarios** para la administradora.
- **Historial de movimientos**, que es la auditoría del inventario.
- **Página de inicio** con lo que hay que atender.
- **Detalles de interfaz**: filtros que se conservan, temporadas con acentos y "Volver" según el origen.
- **README** de la web actualizado.

Cada parte está en su propio PR, todos esperando revisión. En una rama local de integración con todos juntos pasan **112 pruebas automáticas** y la compilación es correcta. Falta la revisión del equipo, fusionar en `develop` y la prueba de extremo a extremo con la API real.

## 1. Objetivo del sprint (web)

Que la administradora tenga **reportes, alertas de stock bajo, gestión de usuarios y auditoría** del inventario, y que la web quede lista y documentada para entregarla a la dueña el 11 de diciembre.

## 2. Actividades

| Fecha | Actividad | Resultado |
|---|---|---|
| 2 dic | Revisión de los reportes de kar5788-S (depende de #54) | [PR #56](https://github.com/RocioCastillo25/ModaDeLiz/pull/56) aprobado; la regla de `develop` todavía pide otra aprobación |
| 2 dic | **Gestión de usuarios**: lista con filtros, alta (también en Keycloak), edición, activar y desactivar | [PR #58](https://github.com/RocioCastillo25/ModaDeLiz/pull/58) |
| 2 dic | **Detalles de interfaz**: stock bajo y agotadas como filtros separados, búsqueda en existencias, filtros en la URL, temporadas con acentos y "Volver" según el origen | [PR #60](https://github.com/RocioCastillo25/ModaDeLiz/pull/60) |
| 2 dic | **Historial de movimientos** de cada existencia (alta, venta, traspaso y ajuste, con quién y cuándo) | [PR #61](https://github.com/RocioCastillo25/ModaDeLiz/pull/61), encima de #60 |
| 2 dic | **Página de inicio** y **README** de la web | [PR #62](https://github.com/RocioCastillo25/ModaDeLiz/pull/62), encima de #61; el catálogo pasa a `/catalogo` |
| 2 dic | Rama local con todos los PRs de la web, resolución de conflictos, pruebas y capturas | 112 pruebas en verde, compilación correcta, 10 capturas |
| 2 dic | Corrección de la tabla de usuarios para que quepa junto al menú lateral | Commit en el PR #58; la tabla ya no necesita barra de desplazamiento a 1280 px |

## 3. Qué hace la web en este sprint

- **Inicio** (`/`): cifras de traspasos que esperan tu acción, traspasos en curso, stock bajo y agotadas. Cada cifra abre su pantalla con el filtro puesto. También tiene listas cortas de lo urgente.
- **Reportes** (`/reportes`): existencias por sucursal, prendas más vendidas (solo la administradora, con periodo) y stock bajo. Se descargan en PDF y Excel con los mismos filtros.
- **Alerta de stock bajo** en la barra superior.
- **Usuarios** (`/usuarios`, solo la administradora): resumen por rol y filtros. Al dar de alta, el rol se elige con su explicación, la sucursal es obligatoria para gerente y empleado, el usuario se sugiere a partir del nombre y la contraseña se confirma. La administradora no puede desactivar su propia cuenta.
- **Historial** (`/existencias/:id/historial`): movimientos con cambio (+/−), cantidad antes → después y quién lo hizo. Muestra entradas, salidas y piezas vendidas.
- **Existencias**: búsqueda; las tarjetas de stock bajo y agotadas son filtros independientes. Los filtros se conservan al volver de una ficha.

## 4. Pruebas

| Verificación | Resultado |
|---|---|
| `npm test` con todos los PRs integrados | **112 pruebas aprobadas, 0 fallidas, 23 grupos** (`pruebas-web.txt`) |
| `npm run build` | Correcto (`build-web.txt`) |
| Reglas probadas sin navegador | Permisos por rol y sucursal, transiciones de traspasos, validación de usuarios (usuario y correo únicos, sucursal obligatoria, no desactivarse a sí misma), filtros de existencias, historial que termina en la cantidad actual, periodo de reportes y descarga de archivos |
| Prueba manual en modo demo | Inicio como gerente y como administradora, existencias, historial, los tres reportes, usuarios y alta con validación (ver capturas) |
| API de la web (sin base de datos) | 53 pruebas aprobadas; las 67 que necesitan PostgreSQL no se corrieron |
| Prueba con la API real y Keycloak | **Pendiente:** Docker no está instalado en la computadora de desarrollo |

## 5. Evidencia (capturas, modo demo)

| Archivo | Qué muestra |
|---|---|
| `01-inicio-gerente.jpg` | Inicio del gerente: traspasos por atender y prendas por agotarse en su sucursal |
| `02-inicio-administradora.jpg` | Inicio de la administradora: todas las sucursales y sección Administración en el menú |
| `03-existencias-gerente.jpg` | Existencias del gerente con resumen, búsqueda y enlace al historial |
| `04-existencias-filtro-agotadas.jpg` | Filtro "Agotadas" activo (solo su tarjeta marcada, filtro en la URL) |
| `05-historial-traspaso-recibido.jpg` | Historial de los jeans en Huauchinango: alta, ventas y el traspaso recibido (+3) |
| `06-reporte-existencias.jpg` | Reporte de existencias por sucursal con descarga en PDF y Excel |
| `07-reporte-mas-vendidos.jpg` | Prendas más vendidas con periodo y número de prendas |
| `08-reporte-stock-bajo.jpg` | Reporte de stock bajo y agotadas |
| `09-usuarios-lista.jpg` | Lista de usuarios con resumen por rol y filtros (nombre y correo en una columna para que quepa con el menú) |
| `10-usuario-nuevo-validacion.jpg` | Alta de usuario con validación (correo inválido, sucursal obligatoria, usuario sugerido) |

## 6. Pendientes y hallazgos

- **Revisión y fusión:** #56 a #62 esperan la aprobación de otra persona. El orden recomendado es #56 → #57 → #58 → #59 → #60 → #61 → #62. Los conflictos entre ellos ya se resolvieron en la rama local de integración; son de "dejar ambos" en el menú, las rutas, los estilos y el modo demo.
- **Tabla de usuarios con el menú lateral (corregido en #58):** al probar todo junto, la columna de botones quedaba fuera a 1280 px. Ahora el nombre y el correo comparten columna y la fecha de alta se oculta en pantallas angostas.
- **Texto de la alerta de stock bajo (#56):** dice "6 con stock bajo, 1 agotada(s)" porque cuenta la agotada dentro de las 6. El reporte y el inicio dicen "5 con stock bajo, 1 agotada". Conviene unificar el texto.
- **Historial en la API:** `GET /inventario/{id}/historial` no revisa la sucursal del gerente. La web solo muestra el enlace en su sucursal, pero la regla debe agregarse en la API (Integrante 1).
- **Prueba de extremo a extremo** con Docker, Keycloak y la base de datos: crear un usuario e iniciar sesión con él, aprobar y recibir un traspaso, y descargar un reporte en PDF.
