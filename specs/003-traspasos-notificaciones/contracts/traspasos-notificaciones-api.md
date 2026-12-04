# Contrato con la API: traspasos y notificaciones

Fuente de verdad: `docs/openapi.yaml` en `develop` (consultado el 2026-12-03). Este archivo resume lo que la app usa. Si el contrato cambia, el contrato manda.

Base de la API: `API_BASE_URL`. Todas las peticiones llevan `Authorization: Bearer <token>` (interceptor, con renovación de sesión del Sprint 2). Errores: `{ "error": "CODIGO", "mensaje": "...", "detalles": [...] }`; la app usa `error` solo para decidir qué hacer y nunca lo muestra.

## GET /traspasos — lista

Visibilidad por rol: el empleado ve las solicitudes que creó; el gerente las de su sucursal (origen o destino). Más recientes primero, máximo 200.

Parámetros opcionales: `estado` (`SOLICITADO`, `APROBADO`, `RECHAZADO`, `EN_CAMINO`, `RECIBIDO`) y `sucursalId` (no se usa).

Respuesta `200`: lista de `Traspaso` con `id`, `id_sucursal_origen`, `sucursal_origen`, `id_sucursal_destino`, `sucursal_destino`, `usuario_solicita`, `solicitante`, `usuario_aprueba`, `aprobador`, `estado`, `fecha_solicitud`, `fecha_actualizacion` y `detalle` (`id_prenda`, `codigo_barras`, `descripcion`, `talla`, `color`, `cantidad`).

Errores: `400 DATOS_INVALIDOS`, `401`.

## POST /traspasos — solicitar piezas

Cuerpo: `{ "idSucursalOrigen": <entero>, "detalle": [ { "idPrenda", "talla", "color", "cantidad" } ] }`.

- `detalle` de 1 a 50 líneas, sin repetir la misma prenda, talla y color; `cantidad` entera mayor o igual a 1.
- **La app no envía `idSucursalDestino`**: para los roles que no son administrador es la sucursal asignada al usuario.
- Nace en estado `SOLICITADO` y **no mueve el stock**; avisa a los gerentes de la sucursal de origen.

Respuesta `201`: el `Traspaso` creado. Errores: `400 DATOS_INVALIDOS`, `401`, `403 PROHIBIDO`, `404 NO_ENCONTRADO`, `409 STOCK_INSUFICIENTE` (en el origen; el cuerpo no documenta la existencia vigente, por eso la app recarga la ficha).

## GET /traspasos/{id} — detalle

Respuesta `200`: un `Traspaso`. Errores: `401`, `403`, `404`.

## PATCH /traspasos/{id}/estado

**No se usa en la app** (acciones de la web, incluido el gerente por decisión de la aclaración).

## GET /notificaciones — avisos del usuario

Parámetros: `soloNoLeidas` (booleano, por defecto falso) y `limite` (1 a 100, por defecto 50). Más recientes primero. Se recomienda consultarla periódicamente (por ejemplo cada 30 s).

Respuesta `200`: lista de `Notificacion` con `id`, `id_traspaso` (puede ser nulo), `tipo`, `mensaje`, `leida` y `creada_en`.

## GET /notificaciones/resumen — indicador

Respuesta `200`: `{ "no_leidas": <entero> }`. Es la consulta periódica del indicador.

## PATCH /notificaciones/{id}/leida

Marca un aviso como leído. Respuesta `200`: la `Notificacion`. Errores: `401`, `404`.

## POST /notificaciones/marcar-leidas

Marca todos los avisos como leídos. Respuesta `200`: `{ "marcadas": <entero> }`.

## Puntos abiertos

| Punto | Con quién | Efecto si no se resuelve |
|-------|-----------|--------------------------|
| ¿`usuario_solicita` es el mismo identificador que `GET /me`? | Integrante 1 | "Mis solicitudes" del gerente no podría separarse de las de su sucursal; se confirma en la prueba real |
| ¿El 409 de `POST /traspasos` trae la existencia vigente? | Integrante 1 | La app recarga la ficha para saberla (ya previsto) |
| ¿Se podrá entregar motivo de rechazo e historial de estados? | Integrante 1 | El detalle solo muestra el estado actual y las fechas |
| Soporte de push en el servidor (ver propuesta) | Integrante 1 | Sin push; los avisos dentro de la app siguen funcionando |

## Resultado de la prueba real (2026-12-04)

Probado con Keycloak, la API y PostgreSQL de `develop` en Docker, y la app en un teléfono Android (capturas 11 a 14 de `docs/evidencia/sprint-3/`).

- `usuario_solicita` es el mismo número que `id` de `GET /me` (ambos enteros): se puede comparar con el usuario autenticado.
- `POST /traspasos` responde 201 con el traspaso; con más piezas de las que tiene el origen responde 409 `STOCK_INSUFICIENTE` y el mensaje indica la existencia.
- El `id` de cada aviso llega como **texto** (`"1"`), no como número. La app lo acepta de las dos formas (corregido en `notificacion_dto.dart`).
- Al aprobar un traspaso (PATCH `/traspasos/{id}/estado`) la API crea un aviso `TRASPASO_APROBADO`; el resumen pasó de 1 a 0 sin leer al abrir el aviso en la app.
- `POST /dispositivos` responde 404: el push no existe aún en la API; la app lo trata sin error.
- Sin motivo de rechazo ni historial de estados en la respuesta (la app solo muestra el estado y quién aprobó o rechazó).
