// POST /dispositivos y DELETE /dispositivos/{token}, y el aviso al teléfono desde los traspasos.
// Contra PostgreSQL real (infra/postgres/init, incluido 04_dispositivos.sql). Sin base se omiten.
const { test, before, after, describe } = require('node:test');
const assert = require('node:assert/strict');

// Se sustituye la validacion del token de Keycloak ANTES de cargar las rutas:
// el encabezado `x-usuario` dice quien hace la peticion.
const auth = require('../src/middlewares/auth');
const usuarios = {};
auth.authenticate = (req, _res, next) => { req.user = usuarios[req.headers['x-usuario']]; next(); };

const app = require('../src/app');
const { pool } = require('../src/db/pool');
const push = require('../src/services/pushService');
const traspasos = require('../src/services/traspasosService');

let dbLista = false;
let servidor;
let base;
const datos = {};
const creados = [];

const conDb = (nombre, fn) =>
  test(nombre, async (t) => {
    if (!dbLista) return t.skip('Sin base de datos: levanta docker compose y aplica 04_dispositivos.sql');
    await fn(t);
  });

async function nuevoUsuario(nombre, rol, sucursal) {
  const { rows } = await pool.query(
    `INSERT INTO usuarios (nombre, email, id_keycloak, rol, id_sucursal_asignada)
     VALUES ($1, $2, gen_random_uuid(), $3, $4) RETURNING id`,
    [nombre, `${nombre.toLowerCase().replace(/\s+/g, '.')}@prueba.local`, rol, sucursal]
  );
  return { id: rows[0].id, rol, sucursalId: sucursal };
}

const registrar = (quien, cuerpo) => fetch(`${base}/dispositivos`, {
  method: 'POST',
  headers: { 'Content-Type': 'application/json', 'x-usuario': quien },
  body: JSON.stringify(cuerpo),
});

const darDeBaja = (quien, token) => fetch(`${base}/dispositivos/${encodeURIComponent(token)}`, {
  method: 'DELETE',
  headers: { 'x-usuario': quien },
});

const duenos = async (token) =>
  (await pool.query('SELECT id_usuario FROM dispositivos WHERE token = $1', [token])).rows.map((r) => r.id_usuario);

before(async () => {
  try {
    await pool.query('SELECT 1 FROM dispositivos LIMIT 1');
    dbLista = true;
  } catch {
    dbLista = false;
  }
  if (!dbLista) return;

  usuarios.ana = await nuevoUsuario('Telefono Ana', 'empleado', 1);
  usuarios.beto = await nuevoUsuario('Telefono Beto', 'empleado', 1);
  usuarios.gerente = await nuevoUsuario('Telefono Gerente Zacatlan', 'gerente', 2);
  const prenda = await pool.query(
    `INSERT INTO prendas (codigo_barras, descripcion) VALUES ($1, 'PRENDA DE PRUEBA PUSH') RETURNING id`,
    [`PUSH-${Date.now()}`]
  );
  datos.prendaId = prenda.rows[0].id;
  await pool.query(
    `INSERT INTO inventario_sucursal (id_prenda, id_sucursal, talla, color, cantidad) VALUES ($1, 2, 'M', 'Rojo', 5)`,
    [datos.prendaId]
  );

  servidor = app.listen(0);
  base = `http://127.0.0.1:${servidor.address().port}/api/v1`;
});

after(async () => {
  servidor?.close();
  if (dbLista) {
    if (creados.length) await pool.query('DELETE FROM traspasos WHERE id = ANY($1)', [creados]);
    await pool.query('DELETE FROM inventario_sucursal WHERE id_prenda = $1', [datos.prendaId]);
    await pool.query('DELETE FROM prendas WHERE id = $1', [datos.prendaId]);
    await pool.query('DELETE FROM usuarios WHERE id = ANY($1)', [Object.values(usuarios).map((u) => u.id)]);
  }
  await pool.end();
});

describe('registro de telefonos', () => {
  const token = `fcm:prueba/${Date.now()}`;

  conDb('registra el telefono del usuario y repetirlo no duplica', async () => {
    assert.equal((await registrar('ana', { token, plataforma: 'android' })).status, 204);
    assert.equal((await registrar('ana', { token, plataforma: 'android' })).status, 204);
    assert.deepEqual(await duenos(token), [usuarios.ana.id]);
  });

  conDb('si otra cuenta entra en el mismo telefono, pasa a ser suyo', async () => {
    assert.equal((await registrar('beto', { token, plataforma: 'android' })).status, 204);
    assert.deepEqual(await duenos(token), [usuarios.beto.id]);
  });

  conDb('nadie puede dar de baja el telefono de otra persona', async () => {
    assert.equal((await darDeBaja('ana', token)).status, 204);
    assert.deepEqual(await duenos(token), [usuarios.beto.id]);
  });

  conDb('la baja es idempotente', async () => {
    assert.equal((await darDeBaja('beto', token)).status, 204);
    assert.deepEqual(await duenos(token), []);
    assert.equal((await darDeBaja('beto', token)).status, 204);
  });

  conDb('datos invalidos dan 400', async () => {
    for (const cuerpo of [{}, { token: '', plataforma: 'android' }, { token: 'x'.repeat(513), plataforma: 'android' }, { token: 'a', plataforma: 'nokia' }]) {
      const r = await registrar('ana', cuerpo);
      assert.equal(r.status, 400);
      assert.equal((await r.json()).error, 'DATOS_INVALIDOS');
    }
  });
});

describe('aviso al telefono desde los traspasos', () => {
  const pedir = (cantidad) => traspasos.crear(usuarios.ana, {
    idSucursalOrigen: 2,
    detalle: [{ idPrenda: datos.prendaId, talla: 'M', color: 'rojo', cantidad }],
  });
  let id;

  conDb('al solicitar, se envia a los gerentes de la sucursal de origen', async (t) => {
    const enviar = t.mock.method(push, 'enviarAvisos', async () => {});
    const traspaso = await pedir(1);
    creados.push(traspaso.id);
    id = traspaso.id;

    assert.equal(enviar.mock.callCount(), 1);
    const [avisos] = enviar.mock.calls[0].arguments;
    const mio = avisos.find((a) => a.id_usuario === usuarios.gerente.id);
    assert.equal(mio.id_traspaso, id);
    assert.equal(mio.tipo, 'TRASPASO_SOLICITADO');
    assert.ok(mio.id, 'lleva el id del aviso guardado');
  });

  conDb('al cambiar el estado, se envia a quien lo solicito', async (t) => {
    const enviar = t.mock.method(push, 'enviarAvisos', async () => {});
    await traspasos.cambiarEstado(usuarios.gerente, id, 'APROBADO');

    const [avisos] = enviar.mock.calls[0].arguments;
    assert.deepEqual(avisos.map((a) => [a.id_usuario, a.tipo]), [[usuarios.ana.id, 'TRASPASO_APROBADO']]);
  });

  conDb('si el traspaso falla, no se envia nada', async (t) => {
    const enviar = t.mock.method(push, 'enviarAvisos', async () => {});
    await assert.rejects(pedir(99), { code: 'STOCK_INSUFICIENTE' });
    assert.equal(enviar.mock.callCount(), 0);
  });
});
