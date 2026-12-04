// CAPA DE NEGOCIO: telefonos del usuario autenticado. Cada quien solo da de baja los suyos.
const repo = require('../repositories/dispositivosRepository');

module.exports = {
  registrar(user, { token, plataforma }) {
    return repo.registrar({ token, plataforma, idUsuario: user.id });
  },

  darDeBaja(user, token) {
    return repo.darDeBaja({ token, idUsuario: user.id });
  },
};
