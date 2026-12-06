# Modelo de datos: Pulido, validación y entrega de la app móvil

El Sprint 4 no crea entidades persistentes de negocio. Usa los modelos existentes y define datos que deben conservarse temporalmente durante flujos de interfaz y aceptación.

## Entidades reutilizadas

### Usuario y sesión

| Dato | Uso en el Sprint 4 | Regla |
|---|---|---|
| Identificador de usuario | Asociar sesión y autorización de operaciones | Proviene del perfil autenticado; no es editable |
| Rol | Mostrar accesos pertinentes y validar el recorrido por rol | Empleado y gerente acceden a móvil; permisos definitivos los decide el servicio |
| Sucursal | Destino de operaciones de inventario/traspasos y contexto de la ficha | Proviene del usuario autenticado |
| `Session.accessToken` | Autenticación de peticiones | Token solo en almacenamiento seguro; nunca se registra ni incluye en evidencia. La contraseña no se persiste. |
| `Session.expiresAt`, `Session.refreshToken`, `Session.refreshExpiresAt` | Vigencia y renovación de sesión | Metadatos de sesión; tokens solo en almacenamiento seguro. No se incluyen en evidencia ni logs. |

### Prenda, existencia e indicador

| Dato | Uso | Validación / presentación |
|---|---|---|
| `Prenda.alertThreshold` (`umbral_alerta` en JSON) | Determinar el indicador contextual | Se mapea del DTO; fallback actual 2 solo cuando el campo no está presente. Para cantidad positiva: `quantity <= alertThreshold` → “Stock bajo”; cero → “Agotado”. |
| `StockItem.quantity` | Cantidad de una prenda, sucursal, talla y color | Entero no negativo; la API conserva la autoridad de las reglas de stock y la app presenta la cantidad confirmada. |
| `Prenda.photoUrl` | Carga de la imagen de ficha | Rutas relativas resueltas con el origen configurado; error de imagen no bloquea el resto de la ficha. |

**Verificación pendiente**: el DTO actual usa umbral 2 cuando `umbral_alerta` no viene. Confirmar que coincide con el contrato real; no persistir ni inferir un umbral distinto en la interfaz. La identidad de modelo canónica es `Prenda.alertThreshold`; el nombre wire es `umbral_alerta`.

### Venta, traspaso y aviso

Se reutilizan `StockItem`, `Transfer` y `AppNotification` existentes. El Sprint 4 no agrega campos de negocio. Los estados de carga/error/reintento y el contexto no sensible después de un 401 son estado efímero de pantalla y se limpian al cerrar sesión.

## Metadatos de la entrega

| Dato | Descripción | Regla |
|---|---|---|
| Nombre y número de versión | Identifican la app instalada y el APK compartido | Deben coincidir con la versión aprobada por el equipo y ser visibles desde Ayuda |
| Canal de distribución | Medio directo para entregar el instalable | Archivo APK copiado al teléfono (cable USB o transferencia directa) por personal autorizado; no hay enlace de descarga. |
| URL API y URL identidad | Destinos de la entrega | `http://<IP-de-la-computadora>:<puerto>` en la red local; se configuran al compilar |
| Modo de datos | Indica si se usan servicios reales o repositorios demo | La entrega debe ser real; los mocks permanecen para pruebas |
| Tipo de compilación | APK de depuración | Sin llave de distribución; su manifiesto permite HTTP |

## Estados de aceptación

- **Listo para instalar**: APK de depuración, configuración real (`USE_MOCK=false`), IP y puertos correctos y versión identificable.
- **Validado**: instalación y recorridos acordados pasan por rol, errores y regresión.
- **Bloqueado**: falta IP estable, firewall o emisor del token aceptado, o cuentas/dispositivos de prueba; no se reporta como entrega validada.
- **Push disponible / no disponible**: condición opcional de plataforma; su ausencia no degrada los avisos internos ni bloquea el resto del flujo.
