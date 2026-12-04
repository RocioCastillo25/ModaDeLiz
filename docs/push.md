# Notificaciones push de traspasos (RF-07)

Además del aviso dentro de la app (`GET /notificaciones`), el servidor puede mandar una notificación al teléfono, aunque la app esté cerrada.

**Estado:** la parte del servidor está programada y probada sin conexión a Firebase. Falta comprobar la entrega en un teléfono real.

## Por qué un servicio externo

`docs/reglas.md` pide justificarlo. Android solo permite despertar una app cerrada por medio de su servicio de mensajería, Firebase Cloud Messaging (FCM). La consulta periódica que ya existe solo funciona con la app abierta.

- **Es opcional:** sin `FIREBASE_SERVICE_ACCOUNT` el servidor no envía nada y todo lo demás funciona igual.
- **Un fallo no afecta al traspaso:** el envío ocurre después de guardar y no se espera su respuesta. No hay reintentos.
- **Qué sale hacia Google:** el token del teléfono, el título, el texto del aviso (sucursal, número de traspaso y piezas) y dos identificadores. No se envían nombres de personas ni correos.

## Cómo funciona

1. La app registra el teléfono con `POST /dispositivos` y lo da de baja con `DELETE /dispositivos/{token}` (ver `docs/openapi.yaml`).
2. Al crear un traspaso o cambiar su estado, el servidor guarda el aviso y lo manda a los teléfonos del destinatario.
3. Si Firebase responde que un teléfono ya no existe, se borra su registro.

## Para activarlo

| Paso | Responsable |
|---|---|
| Crear el proyecto de Firebase y registrar la app Android `com.modadelizz.checklizz` | Integrante 2 |
| Entregar `google-services.json` para la app (se coloca localmente, no se sube) | Integrante 2 |
| Descargar la cuenta de servicio y ponerla en `.env` (abajo) | Integrante 2 |
| Adaptador de Firebase en la app | Integrante 3 |

Para convertir el archivo de la cuenta de servicio a una línea en base64 (PowerShell):

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("cuenta.json"))
```

El resultado va en `.env` como `FIREBASE_SERVICE_ACCOUNT=...`. Es una llave secreta: no se sube al repositorio ni se comparte por chat. Si el valor no se puede leer, la API lo avisa al arrancar y sigue sin push.

## Base de datos que ya existía

Los scripts de `infra/postgres/init` solo corren al crear el volumen. En una base ya creada hay que aplicar el nuevo a mano, antes de usar los endpoints:

```bash
docker exec -i checklizz-postgres psql -U checklizz -d checklizz < infra/postgres/init/04_dispositivos.sql
```

En PowerShell:

```powershell
Get-Content infra/postgres/init/04_dispositivos.sql | docker exec -i checklizz-postgres psql -U checklizz -d checklizz
```
