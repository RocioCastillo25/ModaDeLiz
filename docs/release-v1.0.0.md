# Release v1.0.0 · Entrega a Moda de Lizz

Guía para publicar la versión de entrega y texto del release en GitHub. El detalle de cambios está en [`CHANGELOG.md`](../CHANGELOG.md).

Esta rama (`release/v1.0.0`) ya tiene el CHANGELOG con las secciones `[0.2.0]`, `[0.3.0]` y `[1.0.0]`, y la versión `1.0.0` en `web/package.json`, `web/package-lock.json` y `api/package.json`. La app ya dice `1.0.0+1` en `mobile/pubspec.yaml`.

## 1. Antes de publicar (ronda final)

- [ ] PR #74 (pruebas de aceptación y bitácora al 6 de diciembre) fusionado en `develop`; actualizar esta rama con `develop`.
- [ ] P-00 desde cero: `docker compose down -v`, `docker compose up -d --build`, `/health` responde `ok` y la web pide iniciar sesión.
- [ ] P-07: la prenda dada de alta en la web, con foto y existencias, se ve en un teléfono.
- [ ] MOV-05: solicitar un traspaso desde la app contra la API real y verlo en la web.
- [ ] Prueba en Chrome, Edge y Firefox (`docs/pruebas-aceptacion.md`, sección 6).
- [ ] Cifra final de pruebas de la app (`flutter test`) confirmada por el Integrante 3.
- [ ] Anotar los resultados en `docs/pruebas-aceptacion.md` y ajustar las *Limitaciones conocidas* del CHANGELOG si algo no pasa.

## 2. Publicar (GitFlow)

1. Correr las pruebas en esta rama: `npm test` en `web/` y en `api/` (con la base levantada), `npm run build` en `web/` y `flutter analyze` y `flutter test` en `mobile/`.
2. Generar el APK de entrega con `--dart-define=USE_MOCK=false`, las direcciones de la API y de Keycloak en la red de la tienda y `--dart-define=APP_VERSION=1.0.0`. Si es un APK nuevo, subir el número de compilación a `1.0.0+2` en `mobile/pubspec.yaml`.
3. Subir la rama y abrir el PR `release/v1.0.0` → `main`, con aprobación de otra persona. Fusionar con *merge commit*, no *squash*.
4. Etiqueta anotada `v1.0.0` sobre el commit de la fusión en `main`, y release en GitHub con el texto de abajo y el APK adjunto.
5. PR `main` → `develop` (merge commit) para que `develop` tenga el CHANGELOG y las versiones.
6. Cerrar el issue #20 y anotar la versión en la tabla de aceptación de la dueña.

## 3. Texto del release en GitHub

Título: **CheckLizz 1.0.0 · 11 de diciembre de 2026**

> Versión de entrega a la dueña de Moda de Lizz. Las 5 sucursales comparten un solo inventario: los empleados venden, escanean y piden traspasos desde la app, y la administradora y los gerentes controlan todo desde la web.
>
> **Página web (administradora y gerentes)**
> - Inicio con lo que hay que atender hoy.
> - Traspasos entre sucursales: aprobar, rechazar, enviar y recibir; el inventario se mueve al recibir.
> - Avisos de traspasos en la campana.
> - Reportes de existencias, más vendidos y stock bajo en PDF y Excel, con alerta de stock bajo.
> - Usuarios: alta, edición, activar y desactivar (solo administradora).
> - Historial de movimientos de cada prenda, talla y color: quién cambió qué y cuándo.
> - Catálogo, existencias con filtros, alta de prendas con foto y carga de inventario por CSV.
>
> **App móvil (empleados y gerentes)**
> - Búsqueda, ficha con existencias en las 5 sucursales y señal de stock bajo.
> - Escáner de códigos y venta por pieza.
> - Solicitud de traspasos, "Mis solicitudes" y avisos dentro de la app; el gerente ve los traspasos de su sucursal.
> - Pantalla de Ayuda con la versión, y aviso cuando no se sabe si una venta o un traspaso se registró.
>
> **Cómo correrlo:** `docker compose up -d` en la raíz, en la computadora de la tienda; la web queda en http://localhost:5173. La app se instala con el APK adjunto. Ver `README.md` y el manual de usuario (`docs/manual-usuario.docx`).
>
> **Limitaciones conocidas:** los avisos llegan dentro de la app y en la web, sin push al teléfono; no son en tiempo real (la web consulta cada minuto y la app cada 30 segundos). Detalle en `CHANGELOG.md`.
>
> Versiones anteriores: [v0.1.0](https://github.com/RocioCastillo25/ModaDeLiz/releases/tag/v0.1.0), [v0.2.0](https://github.com/RocioCastillo25/ModaDeLiz/releases/tag/v0.2.0), [v0.3.0](https://github.com/RocioCastillo25/ModaDeLiz/releases/tag/v0.3.0).
