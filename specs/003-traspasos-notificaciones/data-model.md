# Modelo de datos: Traspasos y notificaciones

Los modelos viven en `mobile/lib/data/models/` y se construyen desde los DTO (`mobile/lib/data/dto/`) mediante un Adapter. Los nombres de campo del contrato (`snake_case`) solo aparecen en los DTO.

## Estado de un traspaso (`TransferStatus`)

| Valor | Nombre de la API | Texto en la app | Quién lo cambia |
|-------|------------------|-----------------|-----------------|
| `requested` | `SOLICITADO` | Solicitado | Nace así al solicitar |
| `approved` | `APROBADO` | Aprobado | Web |
| `rejected` | `RECHAZADO` | Rechazado | Web |
| `inTransit` | `EN_CAMINO` | En camino | Web |
| `received` | `RECIBIDO` | Recibido | Web |

Cada estado tiene un ícono propio (se usa junto al texto, nunca solo el color). Un nombre desconocido de la API se trata como error de datos (`TransferFailureType.server`).

**Transiciones válidas** (las aplica la API, la app solo las muestra): `SOLICITADO` a `APROBADO` o `RECHAZADO`; `APROBADO` a `EN_CAMINO`; `EN_CAMINO` a `RECIBIDO`. `RECHAZADO` y `RECIBIDO` son finales.

## Traspaso (`Transfer`)

| Campo | Tipo | Origen en la API | Notas |
|-------|------|------------------|-------|
| `id` | entero | `id` | |
| `originBranchId` | texto | `id_sucursal_origen` | como `Branch.id` (texto) |
| `originBranchName` | texto | `sucursal_origen` | |
| `destinationBranchId` | texto | `id_sucursal_destino` | |
| `destinationBranchName` | texto | `sucursal_destino` | |
| `requesterId` | texto | `usuario_solicita` | se compara con `User.id` de la sesión |
| `requesterName` | texto | `solicitante` | |
| `approverName` | texto, opcional | `aprobador` | solo si ya se aprobó |
| `status` | `TransferStatus` | `estado` | |
| `requestedAt` | fecha | `fecha_solicitud` | |
| `updatedAt` | fecha | `fecha_actualizacion` | |
| `lines` | lista de `TransferLine` | `detalle` | una o más |

Derivados: `totalPieces` (suma de las cantidades de las líneas) y `isMine(User)` (`requesterId == user.id`).

El contrato **no** entrega motivo de rechazo ni historial de cambios de estado; el modelo no los tiene.

## Línea de traspaso (`TransferLine`)

| Campo | Tipo | Origen en la API | Notas |
|-------|------|------------------|-------|
| `prendaId` | entero | `id_prenda` | |
| `barcode` | texto | `codigo_barras` | |
| `description` | texto | `descripcion` | nombre de la prenda |
| `size` | texto | `talla` | |
| `color` | texto | `color` | |
| `quantity` | entero | `cantidad` | mayor que 0 |

## Solicitud de traspaso (`TransferRequest`)

Lo que se envía con `POST /traspasos`.

| Campo | Tipo | Regla |
|-------|------|-------|
| `originBranchId` | entero | Una sucursal distinta de la del usuario y con piezas de la prenda |
| `lines` | lista de `RequestLine` | De 1 a 50 líneas; la misma combinación de talla y color no se repite |

`RequestLine`: `prendaId`, `size`, `color` y `quantity` (`quantity` entero mayor que 0). **No lleva destino**: el servidor lo toma de la sucursal del usuario autenticado.

**Reglas de validación de la app** (la API decide lo demás):
- Al menos una línea; ninguna línea con cantidad vacía, cero, negativa o no entera.
- Sin combinaciones repetidas de talla y color.
- La talla y el color de cada línea salen de las existencias del origen elegido.
- Una cantidad mayor a la existencia visible del origen solo avisa; no bloquea.
- Cambiar el origen con líneas armadas las vacía, previa confirmación.

## Notificación (`AppNotification`)

| Campo | Tipo | Origen en la API | Notas |
|-------|------|------------------|-------|
| `id` | entero | `id` | clave para evitar duplicados |
| `transferId` | entero, opcional | `id_traspaso` | puede faltar |
| `type` | `NotificationType` | `tipo` | |
| `message` | texto | `mensaje` | |
| `read` | booleano | `leida` | |
| `createdAt` | fecha | `creada_en` | |

`NotificationType`: `TRASPASO_SOLICITADO`, `TRASPASO_APROBADO`, `TRASPASO_RECHAZADO`, `TRASPASO_EN_CAMINO` y `TRASPASO_RECIBIDO`. Un tipo desconocido se muestra con su mensaje y un ícono genérico (no se descarta el aviso).

## Resumen de avisos

Un entero `unread` (de `no_leidas`) para el indicador. Se pide por separado de la lista para no descargarla cada 30 segundos.

## Registro del teléfono para push (`PushToken`)

| Campo | Tipo | Notas |
|-------|------|-------|
| `token` | texto | Lo entrega el servicio de mensajería; nunca se imprime ni se guarda en texto plano de uso común |
| `platform` | texto | `android` |

Se envía al servidor al iniciar sesión y se da de baja al cerrar sesión. El endpoint no existe aún (propuesta en `contracts/push-dispositivos-propuesta.md`).

## Errores de traspasos (`TransferFailure`)

| Tipo | Cuándo | Mensaje al usuario |
|------|--------|--------------------|
| `network` | sin conexión o tiempo agotado | "No hay conexión. Revisa tu internet e inténtalo de nuevo." |
| `server` | error 5xx o datos incompletos | "No pudimos completar la operación. Inténtalo de nuevo." |
| `notFound` | 404 | "No encontramos ese traspaso." |
| `insufficientStock` | 409 `STOCK_INSUFICIENTE` | "No hay suficientes piezas en esa sucursal." (con la existencia vigente) |
| `forbidden` | 403 | "No tienes permiso para esta acción." |
| `invalid` | 400 `DATOS_INVALIDOS` | "Revisa los datos e inténtalo de nuevo." |

Un 401 no llega al ViewModel: lo atiende el interceptor (renueva o vuelve al inicio de sesión).
