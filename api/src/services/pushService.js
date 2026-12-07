// CAPA DE NEGOCIO: manda al telefono los avisos de traspasos que ya se guardaron (RF-07).
// El push es un extra: sin Firebase configurado no hace nada, y un fallo nunca afecta al traspaso.
const dispositivos = require('../repositories/dispositivosRepository');
const { leerCredenciales, crearClienteFcm } = require('./fcmCliente');
const config = require('../config/env');

function crearPushService({ repo, cliente }) {
  return {
    async enviarAvisos(avisos) {
      if (!cliente) return;
      for (const aviso of avisos) {
        try {
          const mensaje = {
            titulo: `Traspaso #${aviso.id_traspaso}`,
            texto: aviso.mensaje,
            // `id` de la tabla notificaciones es BIGSERIAL: pg lo entrega como texto
            datos: { idTraspaso: aviso.id_traspaso, idNotificacion: Number(aviso.id) },
          };
          for (const token of await repo.tokensDe(aviso.id_usuario)) {
            if ((await cliente.enviar(token, mensaje)) === 'TOKEN_INVALIDO') await repo.borrarToken(token);
          }
        } catch (e) {
          console.error(`Push no enviado: ${e.message}`);
        }
      }
    },
  };
}

const credenciales = leerCredenciales(config.firebaseCuentaServicio);
if (config.firebaseCuentaServicio && !credenciales) {
  console.error('FIREBASE_SERVICE_ACCOUNT no se pudo leer: las notificaciones push quedan desactivadas');
}

module.exports = crearPushService({
  repo: dispositivos,
  cliente: credenciales ? crearClienteFcm({ credenciales }) : null,
});
module.exports.crearPushService = crearPushService;
