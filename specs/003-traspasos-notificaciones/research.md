# Investigación (Fase 0): Traspasos y notificaciones

No quedan marcadores `NEEDS CLARIFICATION`. Las decisiones de alcance se resolvieron en `/speckit.clarify` (gerente solo ve, avisos dentro de la app y push, varias tallas y colores por solicitud). Las decisiones de los sprints anteriores siguen vigentes salvo donde se indique.

## D1. Notificaciones push: `firebase_messaging` detrás de `PushService`

- **Decisión**: usar Firebase Cloud Messaging (FCM) mediante `firebase_core` y `firebase_messaging`, envuelto por la interfaz propia `PushService` (Adapter). El adaptador real (`FirebasePushService`) se implementa en una fase aparte, condicionada a que existan el proyecto de mensajería y el soporte del servidor. Hasta entonces la app usa un `NoopPushService` y todo lo demás funciona.
- **Servicio externo (justificación que exige VII.5)**: FCM es el servicio de Google que entrega mensajes a teléfonos Android con la app cerrada; no existe una alternativa gratuita y sin servidor propio para Android con esa capacidad. Sin él, el servidor solo puede esperar a que la app se abra.
- **Qué falta y de quién** (no se modifica desde este repositorio):
  1. Un proyecto de Firebase y su archivo de configuración de Android (`google-services.json`), responsabilidad del Integrante 2 o de quien administre la cuenta. **No se sube al repositorio**: se coloca en `mobile/android/app/` de forma local y se excluye en `.gitignore`.
  2. Un endpoint del servidor para registrar y dar de baja el token de cada teléfono ([contracts/push-dispositivos-propuesta.md](contracts/push-dispositivos-propuesta.md)), Integrante 1.
  3. Que el servidor envíe el push al generar cada aviso, Integrante 1.
- **Cómo se evita bloquear el sprint**: el plugin de Gradle de servicios de Google solo se aplica si existe `google-services.json`, para que nadie del equipo falle al compilar sin él; el arranque de Firebase está protegido y, si falla, la app sigue sin push.
- **Alternativas**: OneSignal u otro proveedor (otro servicio externo y otro paquete, sin ventaja aquí); notificaciones locales programadas (no reciben nada del servidor con la app cerrada); consulta periódica en segundo plano (Android la limita y no es fiable); solo avisos dentro de la app (más simple, descartado por la decisión del equipo).

## D2. Avisos dentro de la app: consulta periódica del resumen

- **Decisión**: un `NotificacionesViewModel` único consulta `GET /notificaciones/resumen` (liviano) al iniciar sesión, al volver a primer plano y cada 30 segundos mientras la app está en primer plano; el número resultante alimenta el indicador. La lista completa (`GET /notificaciones`) solo se pide al abrir el centro de avisos y al actualizarlo.
- **Justificación**: el contrato recomienda esa consulta periódica; el resumen es barato y evita pedir la lista cada vez.
- **Ciclo de vida**: la capa de vista observa el ciclo de vida de la app (`AppLifecycleListener`) y avisa al ViewModel (`resume()` y `pause()`); así el ViewModel no importa `material.dart`. El temporizador se cancela al pasar a segundo plano y al cerrar sesión.
- **Fallo de la consulta**: el indicador conserva el último valor válido, o se oculta si no hay ninguno; nunca muestra un número inventado (FR-023).
- **Alternativas**: WebSocket o eventos del servidor (no existen en el contrato); consultar solo al abrir (incumple FR-018).

## D3. Sin duplicados entre push y avisos dentro de la app

- **Decisión**: el servidor es la única fuente de los avisos y su identificador es la clave: la lista se reemplaza por lo que devuelve el servidor y el indicador sale de su resumen. Una notificación push solo "despierta" la app y abre el detalle; no crea un aviso local. Así un mismo cambio no puede verse dos veces (FR-022 y FR-034).
- **Alternativas**: guardar avisos locales al recibir el push (riesgo de duplicados y de desfasar el contador).

## D4. Contrato de traspasos y avisos

- **Decisión**: usar los endpoints `implementado` de `docs/openapi.yaml` de `develop`: `GET` y `POST /traspasos`, `GET /traspasos/{id}`, `GET /notificaciones`, `GET /notificaciones/resumen`, `PATCH /notificaciones/{id}/leida` y `POST /notificaciones/marcar-leidas`. Detalle en [contracts/traspasos-notificaciones-api.md](contracts/traspasos-notificaciones-api.md). `PATCH /traspasos/{id}/estado` no se usa: es solo de la web.
- **Hallazgos del contrato**: el traspaso no trae motivo de rechazo ni historial de estados (solo `fecha_solicitud`, `fecha_actualizacion` y `aprobador`); la lista devuelve como máximo 200, más recientes primero; el empleado solo ve las suyas y el gerente las de su sucursal.
- **Alternativas**: pedir historial y motivo al Integrante 1 (queda como mejora si llegan a tiempo; la app los muestra si el contrato los agrega).

## D5. "Mis solicitudes" y "Traspasos de mi sucursal"

- **Decisión**: ambas son la misma pantalla con dos orígenes de datos. "Mis solicitudes" pide `GET /traspasos` y se queda con las que tienen `usuario_solicita` igual al identificador del usuario de la sesión; "Traspasos de mi sucursal" (solo gerente) muestra todo lo que devuelve la API. El filtro por estado se manda como parámetro `estado`.
- **Justificación**: la API ya aplica la visibilidad por rol; para un empleado ambas listas son iguales y el gerente necesita separar las suyas de las de su sucursal (spec, historia 4).
- **Riesgo**: confirmar con el Integrante 1 que `usuario_solicita` es el mismo identificador de `GET /me`; se verifica en la prueba real.
- **Alternativas**: un parámetro `solicitante=yo` en la API (no existe).

## D6. Armado de la solicitud con varias líneas

- **Decisión**: la solicitud toma una prenda (la de la ficha) y una sucursal de origen elegida entre las que tienen piezas; las líneas (talla, color y cantidad) se eligen solo entre las existencias de ese origen, sin repetir la combinación, con al menos una y como máximo 50. Cambiar el origen vacía la lista previa confirmación. Se envía `POST /traspasos` con `idSucursalOrigen` y `detalle`; **no se envía el destino**: lo toma el servidor de la sesión.
- **Ante el 409**: se vuelve a pedir la ficha para mostrar la existencia vigente del origen y no se crea nada, igual que la venta del Sprint 2.
- **Alternativas**: pedir a varios orígenes a la vez (el contrato lo impide: un origen por solicitud).

## D7. Navegación e indicador en la pantalla principal

- **Decisión**: la pantalla principal pasa a tener "Buscar prendas", "Escanear código", "Mis solicitudes", "Notificaciones" (con el indicador de no leídos) y, solo para gerentes, "Traspasos de mi sucursal". El acceso a "Traspasos" que decía "Próximamente" se reemplaza por "Mis solicitudes". Se sigue con `Navigator`.
- **Justificación**: 5 destinos, ningún enlace profundo salvo el push (se resuelve con el identificador del traspaso).

## D8. Apertura del detalle desde un aviso o un push

- **Decisión**: tocar un aviso con traspaso relacionado marca el aviso como leído (`PATCH .../leida`) y abre el detalle (`GET /traspasos/{id}`); si el aviso no trae traspaso, solo se marca como leído. Un push abre la app en el detalle con el identificador que viaja en el mensaje; con la sesión vencida, primero se inicia sesión y luego se abre.
- **Alternativas**: abrir siempre el centro de avisos (más pasos para el empleado).

## D9. Estados de un traspaso

- **Decisión**: un `enum` `TransferStatus` con `requested`, `approved`, `rejected`, `inTransit` y `received`, que convierte desde y hacia los nombres de la API (`SOLICITADO`, `APROBADO`, `RECHAZADO`, `EN_CAMINO`, `RECIBIDO`). Cada estado tiene texto en español y un ícono propio en el widget compartido `TraspasoStatusBadge`. Un estado desconocido de la API se trata como error de datos, no se inventa.
- **Alternativas**: usar los textos de la API en pantalla (están en mayúsculas y sin acentos).

## D10. Pruebas

- **Decisión**: ViewModels de solicitud, listas, detalle y avisos con repositorios simulados y un `FakePushService`; pruebas de servicio y repositorios reales con adaptadores HTTP falsos (como en el Sprint 2); pruebas de recorrido de pantallas. Casos obligatorios: validación de cantidades y líneas, doble envío, 409, 403, 401 con renovación, filtro por estado, no duplicación de avisos y fallo de la consulta del indicador.
- **Alternativas**: `mocktail` (innecesario con pocos dobles).

## D11. Configuración por entorno

- **Decisión**: se conservan `API_BASE_URL`, `KEYCLOAK_BASE_URL` y `USE_MOCK`. El push no necesita variable propia: se activa por la presencia de la configuración de Firebase en el equipo de compilación.
- **Alternativas**: una variable `ENABLE_PUSH` (más pasos para el equipo, sin ventaja).
