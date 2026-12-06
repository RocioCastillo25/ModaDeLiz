# Contrato del entorno de entrega móvil

Este documento especifica las condiciones que necesita el APK móvil de entrega. El contrato funcional de recursos y respuestas sigue siendo [`docs/openapi.yaml`](../../../docs/openapi.yaml); este feature no cambia endpoints.

## Configuración requerida

La compilación de entrega requiere:

- `USE_MOCK=false`.
- URL HTTPS base de la API, incluyendo `/api/v1`.
- URL HTTPS base de Keycloak, sin ruta de realm; realm `checklizz` y cliente `checklizz-app`.
- Certificados TLS confiables para el almacén del sistema Android en los teléfonos destino.
- Material de firma release provisionado por el custodio, nunca versionado ni impreso en logs.
- Versión y número de build acordados antes de compilar.

El endpoint debe ser accesible desde los dispositivos autorizados mediante red privada. No requiere que el servicio sea público. Una URL Docker interna como `http://api:3000` no es accesible desde el teléfono y no satisface HTTPS.

## Seguridad de configuración

- La aplicación no debe incluir contraseñas de usuarios, credenciales administrativas, llaves privadas, archivos `.env` ni keystores.
- Las URLs de API/identidad pueden ser visibles en el binario; no son secretos. El token y los datos de sesión sí son sensibles.
- El release no debe permitir degradar a HTTP ni activar repositorios mock accidentalmente.
- Si TLS, identidad o conectividad no están disponibles, el flujo de entrega se considera bloqueado, no se presenta como modo real.

## Versión firmada y enlace privado

- El APK se firma con una llave de distribución separada de la llave debug.
- La misma llave debe custodiarse para permitir actualizaciones futuras; su almacenamiento y respaldo se coordinan fuera del repositorio.
- El enlace de descarga es privado y limitado a personas autorizadas. La URL efectiva se comparte por el canal privado acordado y **no se guarda en archivos versionados**. La evidencia del repositorio registra versión, fecha, hash del APK e instrucciones, además del nombre del canal (no el enlace).
- No se publica una URL de prueba ni una compilación demo como si fuera la entrega real.

## Comportamiento de servicios

- El contrato de API de negocio es `docs/openapi.yaml`; roles y restricciones de sucursal se aplican en el servicio.
- Notificaciones dentro de la app son obligatorias para aceptación. Push requiere Firebase, permisos del dispositivo y envío configurado en el servidor; si falta alguno, la app conserva el centro de avisos sin error visible.
- Las imágenes de prenda deben poder descargarse por HTTPS desde la red de prueba.
