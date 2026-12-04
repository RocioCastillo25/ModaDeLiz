// A quien se le envia cada aviso. Repositorio y cliente de Firebase en memoria; sin base de datos.
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const { crearPushService } = require('../src/services/pushService');

const aviso = { id: 9, id_usuario: 4, id_traspaso: 5, mensaje: 'Tu solicitud de traspaso #5 fue aprobada' };

function dobles({ tokens = [], resultados = {} } = {}) {
  const enviados = [];
  const borrados = [];
  const consultas = [];
  return {
    enviados,
    borrados,
    consultas,
    repo: {
      async tokensDe(idUsuario) { consultas.push(idUsuario); return tokens; },
      async borrarToken(token) { borrados.push(token); },
    },
    cliente: {
      async enviar(token, mensaje) {
        enviados.push({ token, mensaje });
        return resultados[token] || 'ENVIADO';
      },
    },
  };
}

describe('enviarAvisos', () => {
  test('manda el aviso a todos los telefonos del destinatario', async () => {
    const d = dobles({ tokens: ['t1', 't2'] });
    await crearPushService(d).enviarAvisos([aviso]);

    assert.deepEqual(d.consultas, [4]);
    assert.deepEqual(d.enviados.map((e) => e.token), ['t1', 't2']);
    assert.deepEqual(d.enviados[0].mensaje, {
      titulo: 'Traspaso #5',
      texto: 'Tu solicitud de traspaso #5 fue aprobada',
      datos: { idTraspaso: 5, idNotificacion: 9 },
    });
  });

  test('da de baja solo los telefonos que Firebase ya no reconoce', async () => {
    const d = dobles({ tokens: ['bueno', 'viejo', 'falla'], resultados: { viejo: 'TOKEN_INVALIDO', falla: 'ERROR' } });
    await crearPushService(d).enviarAvisos([aviso]);
    assert.deepEqual(d.borrados, ['viejo']);
  });

  test('sin Firebase configurado no consulta ni envia nada', async () => {
    const d = dobles({ tokens: ['t1'] });
    await crearPushService({ repo: d.repo, cliente: null }).enviarAvisos([aviso]);
    assert.deepEqual(d.consultas, []);
  });

  test('un fallo de la base o del envio no lanza error', async (t) => {
    t.mock.method(console, 'error', () => {});
    const servicio = crearPushService({
      repo: { async tokensDe() { throw new Error('base caida'); } },
      cliente: { async enviar() { return 'ENVIADO'; } },
    });
    await assert.doesNotReject(servicio.enviarAvisos([aviso]));
  });
});
