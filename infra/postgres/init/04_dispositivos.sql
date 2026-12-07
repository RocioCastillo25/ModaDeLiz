-- =====================================================================
-- CheckLizz - Telefonos registrados para notificaciones push (RF-07)
-- La app registra el token de Firebase al iniciar sesion y lo da de baja al cerrarla.
--
-- OJO: los scripts de /docker-entrypoint-initdb.d solo corren la PRIMERA vez
-- que se crea el volumen. Si ya tienes la base creada, aplica este archivo a mano:
--   docker exec -i checklizz-postgres psql -U checklizz -d checklizz < infra/postgres/init/04_dispositivos.sql
-- (o borra el volumen con `docker compose down -v` y vuelve a levantar).
-- =====================================================================

CREATE TABLE IF NOT EXISTS dispositivos (
    token          VARCHAR(512) PRIMARY KEY,                                  -- identificador de Firebase
    id_usuario     INT NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,    -- quien tiene la sesion abierta
    plataforma     VARCHAR(10) NOT NULL CHECK (plataforma IN ('android')),
    actualizado_en TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_dispositivos_usuario ON dispositivos (id_usuario);
