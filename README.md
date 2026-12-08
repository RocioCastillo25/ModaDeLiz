# Moda de Liz · CheckLizz

Sistema de **inventario conectado y traspasos entre sucursales** para **Moda de Liz**, tienda de ropa con 5 sucursales (Huauchinango, Zacatlán, Chignahuapan, Ahuazotepec y Xicotepec).

## Componentes

| Carpeta | Qué es | Tecnología |
|---|---|---|
| `api/` | API REST con las reglas de negocio | Node.js + Express + PostgreSQL |
| `mobile/` | App para empleados y gerentes | Flutter |
| `web/` | Página para gerentes y administradora (catálogo e inventario) | React + Vite |
| `infra/` | Esquema de base de datos y configuración de Keycloak | PostgreSQL, Keycloak |
| `docs/` | Contrato `openapi.yaml`, bitácora y documentación técnica | Markdown |

## Cómo levantarlo en otra computadora

**Requisitos:** Windows con Docker Desktop abierto (abajo a la izquierda debe decir "Engine running"), Git y unos 6 GB libres en disco.

```bash
git clone https://github.com/RocioCastillo25/ModaDeLiz.git
cd ModaDeLiz
git switch develop
cp .env.example .env
docker compose up -d --build
docker compose ps
```

En PowerShell, el cuarto comando es `Copy-Item .env.example .env`.

La primera vez puede tardar varios minutos (descarga de imágenes y Keycloak importando el realm). Cuando termine, los 5 servicios (`postgres`, `keycloak`, `api`, `web` y `backup`) deben aparecer en `Up`.

| Qué | Dirección |
|---|---|
| Web | http://localhost:5173 |
| API (estado) | http://localhost:3000/health |
| Keycloak | http://localhost:8080 |
| pgAdmin (opcional) | `docker compose --profile tools up -d` → http://localhost:5050 |

**Usuarios de prueba** (solo para la demo):

| Usuario | Contraseña | Rol |
|---|---|---|
| `admin.lizz` | `Admin123!` | administrador |
| `gerente.huauchinango` | `Gerente123!` | gerente |
| `empleado.huauchinango` | `Empleado123!` | empleado (app móvil) |

**Si ya habías levantado el proyecto antes** (tu base de datos ya existe): los scripts de `infra/postgres/init/` solo corren la primera vez. Si la versión nueva trae un script que no tienes (por ejemplo `04_dispositivos.sql`), aplícalo a mano sin borrar datos:

En PowerShell:

```powershell
Get-Content infra/postgres/init/04_dispositivos.sql | docker exec -i checklizz-postgres psql -U checklizz -d checklizz
```

En Git Bash también se puede usar `docker exec -i checklizz-postgres psql -U checklizz -d checklizz < infra/postgres/init/04_dispositivos.sql`.

Con un `git clone` nuevo y volúmenes vacíos no hace falta: se aplican solos.

**Si la computadora ya tenía el proyecto levantado**, clonar en otra carpeta no empieza de cero: Docker usa siempre el mismo nombre de proyecto (`checklizz`), así que el clon nuevo reutiliza los mismos contenedores y la misma base de datos. Para empezar de verdad desde cero hay que borrar antes lo anterior con `docker compose down -v` (**esto borra los datos**).

### Conectar un teléfono

El teléfono debe estar en la misma red wifi que la computadora.

1. Averigua la IP de la computadora con `ipconfig` (la IPv4 del wifi). Procura que no cambie: resérvala en el router o usa el hotspot de la computadora.
2. En `.env`, descomenta `ALLOWED_ISSUERS` y escribe **todos** los emisores, incluida la IP:
   `http://localhost:8080/realms/checklizz,http://10.0.2.2:8080/realms/checklizz,http://TU_IP:8080/realms/checklizz`
   Luego recrea la API: `docker compose up -d api`.
3. Abre los puertos 3000 y 8080 en el firewall (PowerShell como administrador):
   `New-NetFirewallRule -DisplayName "CheckLizz" -Direction Inbound -Protocol TCP -LocalPort 3000,8080 -Action Allow`
4. Compila la app con esa IP (ver `specs/004-cierre-entrega-movil/quickstart.md`). Con el emulador de Android se usa `10.0.2.2` y no hace falta nada de esto.

### Si algo falla

| Síntoma | Qué hacer |
|---|---|
| `port is already allocated` | Otro programa usa el puerto: cambia `POSTGRES_PORT` o `KEYCLOAK_PORT` en `.env` (ver `.env.example`). |
| La web no abre o pide login en bucle | Espera a que Keycloak termine de arrancar y usa una ventana de incógnito nueva. |
| "Invalid username or password" | Usa los usuarios de la tabla; el `admin` de Keycloak es otra cuenta. |
| Docker no responde | Reinicia Docker Desktop (`wsl --shutdown` en PowerShell, y ábrelo de nuevo). |

Para detener el sistema sin perder datos: `docker compose stop`. **No uses `docker compose down -v`**: borra la base de datos.

## Flujo de trabajo (GitFlow)

1. Parte siempre de `develop` actualizada (`git checkout develop && git pull origin develop`).
2. Crea una rama descriptiva (`feature/...`, `fix/...`, `chore/...`, `docs/...`).
3. Abre un Pull Request hacia `develop` usando la plantilla y pide al menos una revisión.
4. Las versiones se publican fusionando `develop` en `main` y etiquetando (`v0.1.0`, `v0.2.0`, …).

Commits en formato [Conventional Commits](https://www.conventionalcommits.org/es/) con la descripción en español.
