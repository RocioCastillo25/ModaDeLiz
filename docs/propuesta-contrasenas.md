# Propuesta: solicitud de cuenta, recuperación y cambio de contraseña

**Estado:** propuesta de la app móvil (6 de diciembre de 2026). Los endpoints **no existen todavía** en
`docs/openapi.yaml`. La app ya tiene las pantallas y funciona con datos simulados (`USE_MOCK=true`);
cuando la API los publique, la implementación real (`ApiAccountRepository`) se conecta sin cambiar pantallas.

**Responsables:** API (Integrante 1), Keycloak (Integrante 2) y la página web de la administradora
(por asignar). La app móvil no modifica `api/`, `infra/` ni `web/`.

## Por qué no hay registro libre

`docs/reglas.md` (XIII.5) deja la gestión de usuarios en la web, y solo la administradora crea cuentas
con su rol y su sucursal (`POST /usuarios`, solo administrador). Si cualquiera pudiera registrarse desde
la app, entraría al inventario real sin autorización. Por eso "Solicitar una cuenta" **no crea la cuenta**:
manda una solicitud que la administradora aprueba desde la web.

## Flujo

1. **Olvidé mi contraseña.** La persona escribe su usuario en la app. La API guarda una solicitud y avisa a
   la administradora. La respuesta es siempre la misma exista o no el usuario (no se revela si existe).
2. **La administradora** ve la solicitud en la web y le asigna una **contraseña temporal** (se la da en
   persona o por el canal que acuerden). La cuenta queda marcada para cambiar la contraseña.
3. **La persona inicia sesión** con la temporal. Como `GET /me` trae `debeCambiarContrasena: true`, la app
   solo le permite cambiarla (no abre el inventario hasta hacerlo).
4. **Cambiar contraseña.** Puede hacerlo también cuando quiera, desde la pantalla principal. Al terminar, la
   app cierra la sesión y pide entrar con la contraseña nueva.

## Endpoints propuestos

| Método y ruta | Quién | Cuerpo | Respuestas |
|---|---|---|---|
| `POST /auth/recuperar-contrasena` | Sin sesión | `{ "usuario": "ana.perez" }` | `202` siempre (exista o no); `400` datos inválidos |
| `POST /auth/solicitar-cuenta` | Sin sesión | `{ "nombre", "correo", "sucursal" }` | `202`; `400` datos inválidos; `409` ya hay una solicitud igual |
| `POST /me/contrasena` | Con sesión | `{ "actual", "nueva" }` | `204`; `400` con `error` = `contrasena_actual_incorrecta` o `contrasena_debil`; `403` |
| `GET /solicitudes-cuenta` (web) | Administrador | — | Lista de solicitudes de cuenta y de recuperación |
| `PATCH /usuarios/{id}/contrasena-temporal` (web) | Administrador | — | `200` con la contraseña temporal; marca `debeCambiarContrasena` |

Cambios al esquema `Perfil` de `GET /me`: agregar `debeCambiarContrasena` (booleano, por defecto `false`).

## Reglas de la contraseña nueva

Mínimo 8 caracteres, una mayúscula y un número. La app lo muestra mientras se escribe y lo exige antes de
enviar; la API debe validarlo también (la regla vive en la API) y responder `contrasena_debil` si no se cumple.

## Seguridad

- Ninguna contraseña (actual, nueva ni temporal) se guarda en el dispositivo ni se imprime.
- `POST /auth/recuperar-contrasena` no revela si el usuario existe.
- La contraseña temporal debe caducar y no poder usarse para nada más que cambiarla.
- Cambiar la contraseña debe invalidar los tokens de renovación anteriores.
- Para limitar abusos, la API debe limitar el número de solicitudes por usuario y por dirección.

## Lo que ya hace la app

| Pieza | Estado |
|---|---|
| Pantallas "Olvidé mi contraseña", "Solicitar una cuenta" y "Cambiar contraseña" | Hechas |
| Cambio obligatorio con contraseña temporal | Hecho (con el usuario de ejemplo `demo.temporal`) |
| Repositorio simulado | Hecho |
| Repositorio real contra estos endpoints | Hecho, sin probar contra la API: faltan los endpoints |
