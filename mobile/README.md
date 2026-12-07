# CheckLizz — app móvil

App móvil de **Moda de Lizz** para que empleados y gerentes consulten el inventario de las
5 sucursales, descuenten piezas y soliciten traspasos. Está hecha con Flutter y Dart.

**Estado actual (Sprint 4, cierre y entrega):** inicio de sesión, búsqueda y ficha de prendas,
escáner de códigos, descuento por venta, solicitud de traspasos, avisos dentro de la app y ayuda.
Las notificaciones push del teléfono quedan fuera de esta entrega: los avisos se ven dentro de la app.

## Requisitos

- Flutter 3.47.2 o compatible y Android SDK.
- Un emulador o un teléfono Android.

## Ejecutar

Con datos de ejemplo (no necesita API):

```text
flutter pub get
flutter run --dart-define=USE_MOCK=true
```

Contra Keycloak y la API reales (contrato en `docs/openapi.yaml`). Para el emulador:

```text
flutter run --dart-define=USE_MOCK=false ^
  --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1 ^
  --dart-define=KEYCLOAK_BASE_URL=http://10.0.2.2:8080
```

`10.0.2.2` es la computadora vista desde el emulador de Android. En un teléfono físico usa la IP de
la computadora en la misma red. Las versiones de depuración aceptan HTTP; la versión release exige
HTTPS. El inicio de sesión pide el token a Keycloak y luego lee el perfil (`GET /me`) y la sucursal
(`GET /sucursales`); ver `specs/001-base-app-movil-login/contracts/auth-api.md`.

La dirección de la API se configura por entorno. No se usan archivos `.env` ni se sube ninguna
contraseña al repositorio.

## Usuarios de ejemplo (solo en modo de prueba)

Contraseña de todos: `demo1234`.

| Usuario | Rol | Sucursal | Qué prueba |
|---|---|---|---|
| `demo.vendedor` | Empleado | Zacatlán | Acceso normal |
| `demo.encargado` | Gerente de tienda | Huauchinango | Acceso normal |
| `demo.admin` | Administrador | (ninguna) | Aviso que dirige a la página web |
| `demo.desactivado` | Empleado | Xicotepec | Mensaje de cuenta desactivada |

En modo de prueba, la pantalla de inicio de sesión muestra la leyenda "MODO DE PRUEBA".

## Pruebas

```text
flutter analyze
flutter test
```

Los ViewModels se prueban sin interfaz y con repositorios simulados.

## Generar el APK

La entrega es **local**: el sistema corre con Docker Compose en una computadora de la tienda y la
app se conecta por HTTP a la IP de esa computadora. Por eso el APK de entrega es de **depuración**
(el único que acepta HTTP) y no se firma ni se crea ninguna llave.

APK de entrega contra el sistema real (usa la IP y los puertos que confirme infraestructura):

```text
flutter build apk --debug ^
  --build-name=1.0.0 --build-number=1 ^
  --dart-define=APP_VERSION=1.0.0 ^
  --dart-define=USE_MOCK=false ^
  --dart-define=API_BASE_URL=http://<IP>:<puerto>/api/v1 ^
  --dart-define=KEYCLOAK_BASE_URL=http://<IP>:<puerto>
```

- `APP_VERSION` debe ser igual a `--build-name`: es la versión que se ve en la pantalla de ayuda.
- Con `USE_MOCK=false`, si falta la dirección de la API o de Keycloak la app lo avisa al abrir, en
  lugar de fallar en silencio.
- Con datos de ejemplo (para demostrar sin el sistema): `--dart-define=USE_MOCK=true`.
- El archivo queda en `build/app/outputs/flutter-apk/app-debug.apk`.

**Instalación:** se entrega el archivo de forma directa (cable USB o transferencia) y se habilita la
instalación de orígenes desconocidos en el teléfono. Con adb:
`adb install -r app-debug.apk`.

**iPhone:** queda pendiente hasta contar con una Mac para compilar y probar. La app es de código
único y no se ha compilado para iOS.

**Para publicar en internet** haría falta HTTPS y un APK de producción firmado; está fuera del
alcance de esta entrega.

## Arquitectura

MVVM con `ChangeNotifier` y `get_it`. Una View nunca llama a la API ni a un Service; los
ViewModels no importan `material.dart`.

```text
lib/
├── main.dart, app.dart
├── core/        # config, di, network, security, theme
├── data/        # models, dto, repositories, services
├── features/    # auth, home, busqueda, ficha_prenda, escaner, venta, traspasos, notificaciones, ayuda
└── shared/      # widgets reutilizables
```

Para cambiar entre datos de ejemplo y API real basta la bandera `USE_MOCK`: el registro de
dependencias (`lib/core/di/service_locator.dart`) elige la implementación del repositorio sin
tocar pantallas ni ViewModels.

## Seguridad

- El token se guarda solo en almacenamiento seguro del dispositivo.
- La contraseña nunca se guarda.
- Un administrador no conserva sesión en el teléfono: se le dirige a la página web.
- Los mensajes de error no revelan información interna ni si un usuario existe.

## Documentación

La especificación, el plan y las tareas de cada sprint están en `specs/` (una carpeta por sprint).
La propuesta de diseño y su verificación están en `docs/diseno-app-movil.md`.
Las reglas del proyecto están en `docs/reglas.md`.
