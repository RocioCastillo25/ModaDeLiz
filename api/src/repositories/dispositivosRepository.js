// CAPA DE DATOS: unico lugar con SQL de los telefonos registrados para push.
const { pool } = require('../db/pool');

module.exports = {
  /** Guarda el telefono; si ya existia (otra cuenta en el mismo telefono) pasa a este usuario. */
  async registrar({ token, idUsuario, plataforma }, db = pool) {
    await db.query(
      `INSERT INTO dispositivos (token, id_usuario, plataforma) VALUES ($1,$2,$3)
       ON CONFLICT (token) DO UPDATE
       SET id_usuario = EXCLUDED.id_usuario, plataforma = EXCLUDED.plataforma, actualizado_en = now()`,
      [token, idUsuario, plataforma]
    );
  },

  /** Baja pedida por el usuario: solo borra el telefono si es suyo. */
  async darDeBaja({ token, idUsuario }, db = pool) {
    await db.query('DELETE FROM dispositivos WHERE token = $1 AND id_usuario = $2', [token, idUsuario]);
  },

  async tokensDe(idUsuario, db = pool) {
    const { rows } = await db.query('SELECT token FROM dispositivos WHERE id_usuario = $1', [idUsuario]);
    return rows.map((r) => r.token);
  },

  /** Para los tokens que Firebase ya no reconoce (app desinstalada, por ejemplo). */
  async borrarToken(token, db = pool) {
    await db.query('DELETE FROM dispositivos WHERE token = $1', [token]);
  },
};
