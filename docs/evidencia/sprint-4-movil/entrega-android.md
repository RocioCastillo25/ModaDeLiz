# Entrega del APK de depuración (T028)

Registro de la primera instalación del APK contra el sistema real (no simulado). No contiene contraseñas, tokens ni datos personales.

## Datos del APK

| Campo | Valor |
|---|---|
| Fecha de compilación y prueba | 7 de diciembre de 2026 |
| Tipo | Depuración (`flutter build apk --debug`), sin firma de distribución |
| Versión (`--build-name` = `APP_VERSION`) | 1.0.0 |
| Build (`--build-number`) | 1 |
| Modo | `USE_MOCK=false` (sistema real) |
| SHA-256 | `76EC30C4A4EE972CE2723B834090B77A683528C5F6DB31AED039EEBA4AE3B8CE` |

Comando usado (con la IP de la computadora de pruebas, sin datos secretos):

```text
flutter build apk --debug --build-name=1.0.0 --build-number=1 --dart-define=APP_VERSION=1.0.0 --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://<IP>:3000/api/v1 --dart-define=KEYCLOAK_BASE_URL=http://<IP>:8080
```

## APK final (T034)

APK compilado con `develop` (commit `c6411aa`), que ya incluye el logo nuevo (PR #89), el icono con el logo completo (PR #88) y las opciones de contraseña ocultas fuera del modo de prueba (PR #83).

| Campo | Valor |
|---|---|
| Fecha | 11 de diciembre de 2026 |
| Versión y build | 1.0.0 (build 1) |
| Modo | `USE_MOCK=false`; apunta a `192.168.137.1`, el punto de acceso de Windows de la computadora que corre el sistema |
| SHA-256 | `781b6ada006f3c9378975f235456ec8c64ea8e7d696c7eebce44ebffa9c95c83` |
| Instalación | Por cable USB (`adb install`) en el realme RMX3890 con Android 15; el hash del APK instalado coincide |
| Verificación | Con los datos de la app borrados, el empleado inicia sesión y llega a la pantalla principal con datos reales; `flutter analyze` sin problemas y 490 pruebas pasan |

El APK lleva la dirección dentro. La computadora debe compartir su punto de acceso, el teléfono conectarse a él y `ALLOWED_ISSUERS` en el `.env` incluir `http://192.168.137.1:8080/realms/checklizz`. Los demás hashes de este archivo son de compilaciones anteriores.

## Datos de la ronda

| Campo | Valor |
|---|---|
| Dispositivo | realme RMX3890 |
| Versión de Android | 15 |
| Versión instalada | 1.0.0 (build 1), confirmada en el dispositivo |
| Red | Wi-Fi doméstico; teléfono y computadora en la misma red local |
| Sistema usado | Docker Compose en una laptop, API en el puerto 3000 y Keycloak en el 8080 |
| Instalación | Por cable USB (`adb install`) |
| Quién prueba | Empleado (usuario de prueba de la sucursal Huauchinango) |

## Recorrido

| Paso | Rol | Resultado | Notas |
|---|---|---|---|
| Instalar y abrir el APK | Empleado | Pasa | Arranca sin errores. |
| Pantalla de inicio de sesión | Empleado | Pasa | No aparece "Modo de prueba". |
| Iniciar sesión con el sistema real | Empleado | Pasa | Llega a la pantalla principal con nombre, rol y sucursal reales y su solicitud de traspaso. Primero falló; ver hallazgo 1. |
| Buscar una prenda | Empleado | Pasa | «Jeans» filtra el catálogo real a «Jeans tiro alto». |
| Abrir la ficha y ver existencias | Empleado | Pasa | Muestra la existencia por sucursal y marca «Tu sucursal». |
| Descontar una pieza | Empleado | Pasa con el APK corregido | Con el APK anterior falló; ver hallazgo 3. Después: «Venta registrada, ahora hay 2 piezas en Huauchinango» y la ficha se actualiza. |
| Ver la señal de existencia baja | Empleado | Pasa | «2 · Stock bajo» con ícono, no solo color. |
| Solicitar un traspaso | Empleado | Pasa | Traspaso #1, de Ahuazotepec a Huauchinango, estado Solicitado; la API lo confirma. |
| Ver avisos | Empleado | Pasa | Tras aprobarlo como administradora por la API, aparece «Tu solicitud de traspaso #1 fue aprobada». |
| Escanear un código conocido y uno desconocido | — | No probado | Falta una etiqueta física. |
| Gerente y administradora en el teléfono, cerrar sesión y sesión vencida | — | No probado | Los permisos de ambos roles solo se comprobaron por la API (la administradora lista usuarios, el gerente recibe 403). |

## Hallazgos

| Número | Descripción | Gravedad | Estado |
|---|---|---|---|
| 1 | El primer inicio de sesión mostró "No pudimos iniciar sesión en este momento". Keycloak emite el token con la IP de la red como emisor y la API lo rechazaba (401, `TOKEN_INVALIDO`) porque esa dirección no estaba en `ALLOWED_ISSUERS`. | Bloqueante hasta corregirlo | Resuelto: se agregó `http://<IP>:8080/realms/checklizz` a `ALLOWED_ISSUERS` en el `.env` y se reinició la API (`docker compose up -d api`). |
| 2 | Si cambia la IP de la computadora hay que actualizar `ALLOWED_ISSUERS` y volver a compilar el APK. | Menor | No aplica a la entrega local: se usa la IP de la laptop de pruebas y se recompila si cambia. |
| 3 | Al confirmar una venta, la app mostró «No pudimos confirmar si se descontó» aunque la API sí descontó la pieza. `POST /ventas` devuelve la fila de inventario sin el nombre de la sucursal y la app lo trataba como error. | Bloqueante | Resuelto en el PR #79: la app acepta la respuesta y conserva el nombre de la sucursal. Se verificó en el teléfono con el APK corregido (hash `0BF19E554611B04BB4D1A5B25BCED2ECC108249940EBFFB1F802DC1C79623CA6`, compilado con el PR #76 y esta corrección; el APK final se vuelve a compilar con la IP de la tienda). |

## Alcance y pendientes

La entrega es solo local (laptop de pruebas): no hay computadora de tienda, IP fija, firewall de tienda ni aceptación de la dueña.

- Sin probar en el teléfono: escáner con una etiqueta física, gerente y administradora, cierre de sesión y sesión vencida.
- Etiqueta `v1.0.0` y release en GitHub con este APK adjunto: la publica Rocío (Integrante 4).
- Las imágenes de Docker las genera Lesly.
