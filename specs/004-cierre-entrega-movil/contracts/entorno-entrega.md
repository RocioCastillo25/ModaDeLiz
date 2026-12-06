# Contrato del entorno de entrega móvil

Este documento especifica las condiciones que necesita el APK móvil de entrega. El contrato funcional de recursos y respuestas sigue siendo [`docs/openapi.yaml`](../../../docs/openapi.yaml); este feature no cambia endpoints.

**Modelo de entrega (ajuste del 2026-12-06)**: la entrega es **local**. El sistema (API, Keycloak y base de datos) corre con Docker Compose en una computadora de la tienda, y los teléfonos se conectan a ella por la red local con la IP de esa computadora. No hay dominio público, Cloudflare Tunnel, HTTPS, certificados ni firma de distribución. El APK es una compilación de **depuración**.

## Configuración requerida

La compilación de entrega requiere:

- `USE_MOCK=false`.
- `API_BASE_URL`: `http://<IP-de-la-computadora>:<puerto-API>/api/v1` (puerto por defecto 3000).
- `KEYCLOAK_BASE_URL`: `http://<IP-de-la-computadora>:<puerto-Keycloak>`, sin ruta de realm (puerto por defecto 8080); realm `checklizz` y cliente `checklizz-app`.
- Versión y número de build acordados antes de compilar (`APP_VERSION` igual a `--build-name`).
- Compilación de depuración (`flutter build apk --debug`): el manifiesto de depuración ya incluye `usesCleartextTraffic`, y la versión release no lo permite.

## Condiciones del entorno local (a cargo de los responsables de infraestructura y API)

- Los teléfonos y la computadora están en la misma red Wi-Fi. La IP de la computadora debe ser estable (reservada en el router o fija), porque queda escrita en el APK.
- El firewall de la computadora permite entrar a los puertos de la API y de Keycloak.
- La API acepta el emisor del token que genera Keycloak con esa IP: `ALLOWED_ISSUERS` debe incluir `http://<IP>:<puerto-Keycloak>/realms/checklizz` (ver `.env.example`).
- El realm de Keycloak acepta HTTP (`sslRequired: none` en `infra/keycloak/realm-checklizz.json`).
- Una URL Docker interna como `http://api:3000` no es accesible desde el teléfono y no sirve como destino.

## Seguridad de configuración

- La aplicación no debe incluir contraseñas de usuarios, credenciales administrativas, llaves privadas ni archivos `.env`.
- Las URLs de API e identidad pueden ser visibles en el binario; no son secretos. El token y los datos de sesión sí son sensibles y siguen en almacenamiento seguro.
- **Riesgo aceptado y documentado**: por HTTP, el usuario, la contraseña al iniciar sesión y el token viajan sin cifrar dentro de la red de la tienda. Es válido solo para la entrega local; publicar el sistema en internet exigiría HTTPS.
- La compilación de entrega no debe activar repositorios mock por accidente.
- Si la computadora, la red o Keycloak no están disponibles, el flujo se considera bloqueado y no se presenta como modo real.

## Entrega del instalable

- El APK de depuración se entrega de forma directa: archivo copiado al teléfono (cable USB o transferencia directa). No hay enlace de descarga ni canal privado en línea.
- El teléfono debe permitir instalar apps de orígenes desconocidos; las instrucciones lo explican.
- La evidencia del repositorio registra versión, fecha, hash del APK, la IP/puertos usados como dato no secreto y las instrucciones de instalación.
- No se entrega una compilación demo (con datos de ejemplo) como si fuera la entrega real.

## Comportamiento de servicios

- El contrato de API de negocio es `docs/openapi.yaml`; roles y restricciones de sucursal se aplican en el servicio.
- Notificaciones dentro de la app son obligatorias para aceptación. Push requiere Firebase, permisos del dispositivo, internet y envío configurado en el servidor; si falta alguno, la app conserva el centro de avisos sin error visible.
- Las imágenes de prenda se descargan por HTTP desde la API local (la API resuelve las rutas relativas contra el origen configurado).
