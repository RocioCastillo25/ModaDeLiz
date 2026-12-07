# Interfaces internas: Traspasos y notificaciones

Contratos entre capas de la app. Cada interfaz de repositorio tiene implementación real y simulada, intercambiables en `core/di/service_locator.dart`.

## TraspasoRepository

```dart
abstract class TraspasoRepository {
  /// Traspasos visibles para el usuario (la API aplica la visibilidad por rol),
  /// más recientes primero. Con [status] filtra por estado.
  Future<List<Transfer>> list({TransferStatus? status});

  /// Detalle de un traspaso. Lanza [TransferFailure] (`notFound` si no existe).
  Future<Transfer> getById(int id);

  /// Registra una solicitud. Devuelve el traspaso creado en estado `requested`.
  /// Fallos: `insufficientStock`, `forbidden`, `invalid`, `notFound`, `network`, `server`.
  Future<Transfer> request(TransferRequest request);
}
```

Real: `ApiTraspasoRepository` (usa `TransferService`). Simulada: `MockTraspasoRepository`, con traspasos en los 5 estados, de varios solicitantes y sucursales, y una solicitud que se agrega en memoria al enviar.

## NotificacionRepository

```dart
abstract class NotificacionRepository {
  Future<int> unreadCount();                       // GET /notificaciones/resumen
  Future<List<AppNotification>> list();            // GET /notificaciones
  Future<AppNotification> markRead(int id);        // PATCH /notificaciones/{id}/leida
  Future<int> markAllRead();                       // POST /notificaciones/marcar-leidas
}
```

Real: `ApiNotificacionRepository`. Simulada: `MockNotificacionRepository`, con avisos leídos y no leídos y un método de pruebas para "llegar" un aviso nuevo.

## PushRegistrationRepository

```dart
abstract class PushRegistrationRepository {
  /// Registra el token del teléfono en el servidor. No lanza error si el
  /// servidor aún no soporta push (404): devuelve `false`.
  Future<bool> register(String token);

  /// Da de baja el token (al cerrar sesión). Idempotente.
  Future<void> unregister(String token);
}
```

Real: `ApiPushRegistrationRepository` (propuesta: [push-dispositivos-propuesta.md](push-dispositivos-propuesta.md)). Simulada: `MockPushRegistrationRepository`.

## PushService (Adapter sobre `firebase_messaging`)

```dart
abstract class PushService {
  /// `false` si esta compilación no tiene servicio de mensajería (sin
  /// Firebase configurado): la app no ofrece activar el push.
  bool get isAvailable;

  /// Pregunta al sistema por el permiso de notificaciones. Solo se llama
  /// después de explicar su uso.
  Future<PushPermission> requestPermission();

  /// Token del teléfono, o `null` si el servicio no está disponible.
  Future<String?> getToken();

  /// Se emite el identificador del traspaso cuando se toca una notificación
  /// (con la app en segundo plano o cerrada).
  Stream<int> get openedTransfers;

  Future<void> dispose();
}
```

`PushPermission`: `granted`, `denied` o `unavailable`. Implementaciones: `NoopPushService` (por defecto; sin Firebase), `FirebasePushService` (fase de push; único archivo que importa `firebase_messaging`) y `FakePushService` (pruebas).

## ViewModels (sin importar `material.dart`)

| ViewModel | Estado | Acciones |
|-----------|--------|----------|
| `SolicitudViewModel` | `editing`, `confirming`, `submitting`, `done`, `error`, `insufficient`; origen, líneas | `selectOrigin(branch)`, `addLine(size, color)`, `removeLine(i)`, `setQuantity(i, text)`, `confirm()`, `backToEditing()`, `submit()`; valida entero positivo, sin repetidos y al menos una línea; bloquea doble envío y falta de conexión; ante 409 consulta la ficha |
| `MisSolicitudesViewModel` | `loading`, `data`, `empty`, `error`; filtro de estado; modo (`mine` o `branch`) | `load()`, `setStatus(status)`, `refresh()`, `retry()` |
| `TraspasoDetalleViewModel` | `loading`, `data`, `error` | `load(id)`, `refresh()` |
| `NotificacionesViewModel` (único) | `unread` (o desconocido), lista, `loading`, `error` | `start()`, `stop()`, `resume()`, `pause()`, `refreshSummary()`, `loadList()`, `open(notification)`, `markAllRead()`, `reset()` |
| `PushViewModel` o lógica en `NotificacionesViewModel` | permiso explicado, token registrado | `explainAndRegister()`, `onTransferOpened(id)`, `unregister()` |

Reglas comunes: cada ViewModel declara sus estados con un `enum` propio; las Views solo escuchan; ningún ViewModel conoce widgets ni dio; el temporizador de avisos se cancela al pasar a segundo plano y al cerrar sesión.
