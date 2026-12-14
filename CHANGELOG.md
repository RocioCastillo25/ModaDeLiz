# Cambios

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y [versionado semántico](https://semver.org/lang/es/).

## [1.0.2] · 14 de diciembre de 2026

Corrección de la app móvil. La web, la API y los datos iniciales no cambian respecto a la 1.0.1.

### App móvil
- Las fotos de las prendas se ven completas en la lista y en la ficha, sin recortes arriba y abajo, con fondo rosa suave a los lados, como en la web (#101).

### Documentación
- APK de entrega nuevo, compilado desde `develop` con el #101: versión 1.0.0 (build 1), apunta a `192.168.137.1`, SHA-256 `7e4b1017c1221354db9e6ad27618aaea91a6e684c854df1e5de4cf2ace1f6ccc`. Sustituye al APK `781b6ada…` de la 1.0.0, que ya no se conserva (#101).

## [1.0.1] · 14 de diciembre de 2026

Corrección sobre la versión de entrega. La app móvil no cambia: sigue el APK 1.0.0 (build 1).

### API y datos iniciales
- Las 4 prendas de ejemplo traen foto en el sistema real. Las imágenes vienen dentro de la imagen de la API (`api/fotos-iniciales/`) y se sirven en `/uploads/prendas/`, así que una instalación nueva las muestra en la web y en la app sin subirlas a mano (#99).

### Web
- `react-router-dom` 7.6.2 → 7.18.7 por avisos de seguridad de severidad alta (redirecciones abiertas, entre otros). `npm audit --omit=dev` queda en 0 vulnerabilidades (#97).

### Documentación
- Hash y dirección del APK de entrega: apunta a `192.168.137.1`, la zona con cobertura inalámbrica móvil de Windows de la computadora que corre el sistema (#98).
- Cartel de la app con QR de descarga, video, antecedentes, objetivos, metodología, materiales, interfaces, resultados y referencias (#96).

### Limitaciones conocidas
- En una instalación que ya existía, las fotos de las prendas de ejemplo no aparecen solas: los datos iniciales solo se cargan al crear el volumen de PostgreSQL. Se asignan con el `UPDATE` de `docs/release-v1.0.1.md` o subiendo la foto desde la web.
- Para conectar el teléfono, `ALLOWED_ISSUERS` en el `.env` debe incluir `http://192.168.137.1:8080/realms/checklizz` y la computadora debe compartir su zona con cobertura.

## [1.0.0] · 11 de diciembre de 2026

Versión de entrega a la dueña de Moda de Lizz. Reúne lo de las versiones 0.1.0 a 0.3.0 y agrega el cierre de la app móvil: las 5 sucursales comparten un solo inventario; los empleados venden, escanean y piden traspasos desde la app, y la administradora y los gerentes controlan todo desde la web. Se instala en la computadora de la tienda con Docker Compose, sin dominio ni servicios externos.

### App móvil
- Al arrancar, una compilación que usa el sistema real revisa las direcciones de la API y de Keycloak; si faltan o no son válidas, muestra un aviso en lugar de abrir a medias. Acepta `http://` para la red local de la tienda (#73).
- Señal de "Stock bajo" y "Agotado" con texto e ícono en la ficha, con la regla `cantidad <= umbral_alerta` (#73).
- Pantalla de Ayuda con la versión de la app (`APP_VERSION`) (#73).
- Si la conexión falla después de enviar una venta o un traspaso, la app avisa que no se sabe si se registró y pide revisar antes de reintentar; nunca lo reenvía sola (#73).
- Sin desbordes con la letra al 150 % y al 200 %, mejor contraste, rediseño de inicio de sesión y pantalla principal, y logo e ícono nuevos (#73).
- Pruebas de listas extensas y matriz de estados de pantalla (#73).
- Menú lateral con las secciones, cambiar contraseña y cerrar sesión, en lugar de la barra inferior; la pantalla principal muestra "Mis últimas solicitudes" y "Avisos recientes" (#76).
- Pantallas para solicitar una cuenta, recuperar la contraseña y cambiarla (#76). Como la API todavía no tiene esas rutas, solo aparecen en modo de prueba (#83).
- Al confirmar una venta con el sistema real, la app ya no dice "No pudimos confirmar si se descontó" cuando la API sí descontó la pieza (#79).
- Logo nuevo de Moda D'Liz en la pantalla de carga y en el inicio de sesión (#89), y en el ícono de Android (#88).

### Web
- Las cifras "Traspasos esperan tu acción" y "Traspasos en curso" del inicio abren la lista de traspasos ya filtrada, y las tablas caben en pantallas de 1024 px (#84).
- El saludo del inicio va en una franja rosa con el logo nuevo de Moda D'Liz, que también se usa en la barra, el inicio de sesión de demostración y el ícono de la pestaña (#87).
- Acentos corregidos en los mensajes de la API, los datos iniciales y el modo demo: Dueña, Zacatlán, Suéter, inválido, petición, código, entre otros (#87).

### Inicio de sesión
- La pantalla de Keycloak usa el tema `checklizz`: tonos rosas, el logo de Moda D'Liz, siempre en modo claro y textos en español (#87).

### Documentación y proceso
- Especificación, plan y tareas del Sprint 4 de la app (#72) y propuesta de sistema de diseño en `docs/diseno-app-movil.md` (#73).
- Pruebas de aceptación y bitácora al 6 de diciembre (#74).
- Guía en el README para levantar el sistema en otra computadora (#77).
- Evidencia de la app con el sistema real: APK de depuración (#78), recorrido del empleado en un teléfono Android y 488 pruebas de la app (#80), APK final con su SHA-256 (#81, #90).
- Prueba de navegadores N-01 a N-11 en Chrome, Edge y Firefox (#84).
- Documento técnico actualizado, documento de metodología y cartel del proyecto (#85).
- Entrega ajustada al alcance local: sin computadora de tienda, IP fija ni aceptación de la dueña (#81).

### Limitaciones conocidas
- Los avisos de traspasos se ven dentro de la app y en la campana de la web; el push al teléfono con Firebase no se activa en esta entrega (el servidor ya lo soporta, #67).
- La versión *release* de Android no permite HTTP por defecto: en la tienda se instala la compilación de depuración o una con HTTP habilitado hacia la IP local.
- Los avisos no llegan en tiempo real: la web consulta el contador cada minuto y la app cada 30 segundos.
- Recuperar o cambiar la contraseña desde la app solo funciona en modo de prueba. Con el sistema real, la administradora la restablece en la consola de Keycloak (propuesta en `docs/propuesta-contrasenas.md`).
- En una instalación que ya existía, los datos iniciales y el realm de Keycloak no se vuelven a cargar: los nombres con acento y el tema de inicio de sesión se aplican con los pasos del #87.

## [0.3.0] · 6 de diciembre de 2026

Cierre del Sprint 3: traspasos y avisos en la app móvil, y la página web completa con traspasos, reportes, usuarios, avisos e historial.

### App móvil
- Solicitud de traspasos desde la ficha, con una o varias tallas y colores, confirmación y existencia vigente ante un 409 (#66).
- "Mis solicitudes" con filtro por estado y detalle del traspaso en solo lectura (#66).
- Avisos dentro de la app: campana con el número de no leídos, centro de avisos y "Marcar todo como leído" (#66).
- Vista de solo lectura de los traspasos de la sucursal para el gerente (#66).
- Fotos de las prendas y búsqueda de talla sin distinguir mayúsculas (#55).

### Página web
- Mesa de control de traspasos: aprobar, rechazar, marcar en camino y recibir; al recibir se mueve el inventario (RF-11) (#54).
- Reportes de existencias, más vendidos y stock bajo en PDF y Excel, con alerta de stock bajo (RF-13, RF-14, RF-15) (#56, #70).
- Gestión de usuarios para la administradora (#58).
- Campana de avisos con las notificaciones de traspasos (RF-07) (#59, #65).
- Historial de movimientos de cada existencia (#61).
- Menú según el rol, menú lateral agrupado con contador de traspasos y página de inicio (#52, #57, #62).
- Subida de la foto de la prenda, catálogo en cuadrícula, filtros que se conservan, temporadas con acentos y "Volver" según el origen (#53, #60).

### API
- Registro de teléfonos y envío de push de los avisos de traspaso (#67).
- Suma de inventario con bloqueo de fila en `POST /inventario/entradas` (#71).
- El historial se limita a la sucursal del gerente (#70).

### Infraestructura
- Servicio `web` en `docker compose` y arreglo del inicio de sesión (#50).
- Entorno de desarrollo con Dev Container (#51).

### Documentación y proceso
- Evidencia de la web de los sprints 3 y 4 y de las pruebas de integración con Docker (#63, #69).
- Pruebas de aceptación, bitácora, documento técnico y manual de usuario (#68).
- `main` llevado a `develop` después de la v0.1.0 (#64).

## [0.2.0] · 27 de noviembre de 2026

Cierre del Sprint 2 de la app móvil: venta por pieza, escáner de códigos y navegación.

### App móvil
- Descuento de piezas por venta desde la ficha, solo de la sucursal del usuario, con confirmación y protección contra doble toque (#49).
- Existencia insuficiente (409): la app consulta la ficha y muestra la existencia vigente sin descontar nada (#49).
- Escáner de códigos con la cámara, con captura manual si se niega el permiso y linterna (#49).
- Navegación desde la pantalla principal a búsqueda, escáner, ficha y venta (#49).

### Documentación y proceso
- Pruebas de aceptación, bitácora y presentación de cierre (#47).

## [0.1.0] · 27 de noviembre de 2026

Primera versión entregable: fundamentos, inventario base, página web de catálogo e inventario y búsqueda en la app móvil.

### Infraestructura
- `docker-compose.yml` con PostgreSQL 16, Keycloak 26 y la API; pgAdmin opcional con `--profile tools` (#6).
- Realm de Keycloak con los roles `administrador`, `gerente` y `empleado`, el cliente `checklizz-app` y usuarios de prueba (#6).
- Esquema relacional, datos semilla de las 5 sucursales y modelo relacional documentado (#2).
- Respaldo diario de la base con `pg_dump` a las 10:00 p. m. (RNF-08) (#45).

### API
- API REST con Express, validación de tokens JWT de Keycloak y permisos por rol y sucursal (#3).
- Prendas, inventario por prenda + sucursal + talla + color, ventas con bloqueo de fila y auditoría de cada cambio (#3).
- Traspasos entre sucursales: solicitud, consulta, cambio de estado con movimiento de stock y notificaciones (RF-06, RF-07) (#29, #30).
- Reportes de existencias, más vendidos y stock bajo, descargables en PDF y Excel (RF-13, RF-14, RF-15) (#32).
- Foto de prenda (JPG, PNG o WebP hasta 5 MB) (#45).
- Contrato `docs/openapi.yaml`.

### Página web
- Catálogo de prendas con búsqueda y ficha con existencias por sucursal; existencias con filtro de stock bajo (#38).
- Alta y edición de prendas (#39, #40).
- Carga inicial de inventario por filas y por CSV, en modos *Sumar* y *Reemplazar* (#41, #42).
- Inicio de sesión con Keycloak (PKCE) o modo demostración con datos simulados.

### App móvil
- Estructura MVVM, inyección de dependencias, tema visual e inicio de sesión con Keycloak y la API (#1, #5).
- Búsqueda de prendas con filtros, ficha con existencias en las 5 sucursales y renovación automática de la sesión (#46).

### Documentación y proceso
- Repositorio reestructurado con plantillas de Pull Request e issues; `main` y `develop` protegidas (#4).
- README sin el módulo de asistencia, que quedó fuera de alcance (#31).
- Documento técnico final: arquitectura, SOLID, patrones, GitFlow y Docker (#43).

### Limitaciones conocidas
- Escáner de códigos y descuento por venta en la app: pendientes (Sprint 2).
- Pantallas de traspasos y reportes en la web: pendientes (Sprints 3 y 4); la API ya los ofrece.
- La suma en la carga inicial no es atómica (ver documento técnico, sección 10).

[1.0.2]: https://github.com/RocioCastillo25/ModaDeLiz/releases/tag/v1.0.2
[1.0.1]: https://github.com/RocioCastillo25/ModaDeLiz/releases/tag/v1.0.1
[1.0.0]: https://github.com/RocioCastillo25/ModaDeLiz/releases/tag/v1.0.0
[0.3.0]: https://github.com/RocioCastillo25/ModaDeLiz/releases/tag/v0.3.0
[0.2.0]: https://github.com/RocioCastillo25/ModaDeLiz/releases/tag/v0.2.0
[0.1.0]: https://github.com/RocioCastillo25/ModaDeLiz/releases/tag/v0.1.0
