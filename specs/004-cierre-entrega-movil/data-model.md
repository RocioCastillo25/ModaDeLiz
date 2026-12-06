# Modelo de datos: Pulido, validación y entrega de la app móvil

El Sprint 4 no crea entidades persistentes de negocio. Usa los modelos existentes y define datos que deben conservarse temporalmente durante flujos de interfaz y aceptación.

## Entidades reutilizadas

### Usuario y sesión

| Dato | Uso en el Sprint 4 | Regla |
|---|---|---|
| Identificador de usuario | Asociar sesión y autorización de operaciones | Proviene del perfil autenticado; no es editable |
| Rol | Mostrar accesos pertinentes y validar el recorrido por rol | Empleado y gerente acceden a móvil; permisos definitivos los decide el servicio |
| Sucursal | Destino de operaciones de inventario/traspasos y contexto de la ficha | Proviene del usuario autenticado |
| Token y expiración | Autenticación de peticiones | Token solo en almacenamiento seguro; nunca se registra ni incluye en evidencia |

### Prenda, existencia e indicador

| Dato | Uso | Validación / presentación |
|---|---|---|
| Prenda | Ficha, descripción e imagen | Campos adaptados desde la respuesta del servicio |
| Existencia | Cantidad de una prenda, sucursal, talla y color | La API garantiza reglas de stock; la app muestra la cantidad confirmada |
| Umbral de alerta | Determinar el indicador contextual | Cantidad positiva e igual o menor al umbral → “Stock bajo”; cantidad cero → “Agotado”; texto e ícono además del color |
| URL de imagen | Carga de la imagen de ficha | Rutas relativas resueltas con el origen configurado; error de imagen no bloquea el resto de la ficha |

**Dato incompleto**: el DTO actual usa umbral 2 cuando `umbral_alerta` no viene. Debe verificarse que sea coherente con el contrato real; no persistir ni inferir un umbral distinto en la interfaz.

### Venta, traspaso y aviso

Se reutilizan `StockItem`, `Transfer` y `AppNotification` existentes. El Sprint 4 no agrega campos de negocio. Los estados de carga/error/reintento y el contexto no sensible después de un 401 son estado efímero de pantalla y se limpian al cerrar sesión.

## Metadatos de la entrega

| Dato | Descripción | Regla |
|---|---|---|
| Nombre y número de versión | Identifican la app instalada y el APK compartido | Deben coincidir con la versión aprobada por el equipo y ser visibles desde Ayuda |
| Canal de distribución | Enlace directo privado del instalable | Solo accesible a la dueña y personal autorizado |
| URL API y URL identidad | Destinos del release | HTTPS y certificados confiables desde los teléfonos de prueba; se configuran al compilar |
| Modo de datos | Indica si se usan servicios reales o repositorios demo | La entrega debe ser real; los mocks permanecen para pruebas |
| Firma del APK | Identidad que permite validar/actualizar la app | Llave externa al repositorio, custodio y respaldo documentados fuera de Git |

## Estados de aceptación

- **Listo para instalar**: APK release firmado, configuración real, TLS válido y versión identificable.
- **Validado**: instalación y recorridos acordados pasan por rol, errores y regresión.
- **Bloqueado**: falta endpoint/certificado HTTPS, llave de firma o cuentas/dispositivos de prueba; no se reporta como entrega validada.
- **Push disponible / no disponible**: condición opcional de plataforma; su ausencia no degrada los avisos internos ni bloquea el resto del flujo.
