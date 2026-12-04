# Propuesta de contrato: notificaciones push (registro de teléfonos)

**Estado**: PROPUESTA. No existe en `docs/openapi.yaml`. Esta app no puede crear estos endpoints: `api/` pertenece al Integrante 1. Se documenta aquí para acordarlo con él y con el Integrante 2 antes de implementar el adaptador real.

## Por qué hace falta

Las notificaciones push (decisión de `/speckit.clarify` del 2026-12-03) llegan al teléfono por un servicio de mensajería en la nube. Cada instalación de la app recibe un identificador (token) de ese servicio. El servidor necesita conocer ese token para enviar el aviso al usuario correcto, y olvidarlo al cerrar sesión.

## Endpoints propuestos

### POST /dispositivos

Registra o actualiza el teléfono del usuario autenticado.

Cuerpo: `{ "token": "<texto>", "plataforma": "android" }`.

- Si el token ya existe para otro usuario, pasa al usuario autenticado (mismo teléfono con otra cuenta).
- Respuesta `204` o `200`. Errores: `400 DATOS_INVALIDOS`, `401`.

### DELETE /dispositivos/{token}

Da de baja el token (al cerrar sesión). Respuesta `204`. Es idempotente: un token desconocido no es error.

## Qué debería hacer el servidor

1. Al generar un aviso de traspaso (`TRASPASO_SOLICITADO`, `_APROBADO`, `_RECHAZADO`, `_EN_CAMINO`, `_RECIBIDO`), enviar un mensaje a los tokens del destinatario, además de guardar el aviso como hoy.
2. Contenido del mensaje: título y texto en español, y datos `{ "idTraspaso": <entero>, "idNotificacion": <entero> }` para que la app abra el detalle y no duplique el aviso.
3. Eliminar los tokens que el servicio de mensajería reporte como inválidos.
4. No enviar datos personales en el mensaje: solo el texto del aviso.

## Qué hace la app

- Al iniciar sesión y con el permiso concedido: pide el token y llama a `POST /dispositivos`.
- Al cerrar sesión: llama a `DELETE /dispositivos/{token}` y descarta el token local.
- Si el endpoint responde `404` (aún no existe) o falla, la app **no muestra error** y sigue con los avisos dentro de ella.
- Al tocar la notificación: abre el detalle del traspaso (`idTraspaso`) y deja el aviso como leído (`idNotificacion`).

## Responsables y pasos fuera de este repositorio

| Paso | Responsable |
|------|-------------|
| Crear el proyecto de mensajería y entregar `google-services.json` (se coloca localmente, no se sube) | Integrante 2 |
| Credenciales del servidor para enviar mensajes (variable de entorno, nunca en el repositorio) | Integrante 2 |
| Endpoints `/dispositivos` y el envío del push | Integrante 1 |
| Adaptador real `FirebasePushService`, permisos, registro y apertura del detalle | Integrante 3 (esta app) |
