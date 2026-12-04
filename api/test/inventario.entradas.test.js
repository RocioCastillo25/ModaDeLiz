// Pruebas de integracion de las entradas de inventario (sumar piezas) contra PostgreSQL real.
// Requisitos: `docker compose up -d` corriendo. Si no hay base, las pruebas se omiten.
// Ejecutar desde api/:  npm test
const { test, before, after, describe } = require('node:test');
const assert = require('node:assert/strict');
const { pool } = require('../src/db/pool');
const servicio = require('../src/services/inventarioService');

let dbLista = false;
let idPrenda;

const admin = { id: 1, rol: 'administrador', sucursalId: null };
const gerente1 = { id: 2, rol: 'gerente', sucursalId: 1 };

const conDb = (nombre, fn) =>
  test(nombre, async (t) => {
    if (!dbLista) return t.skip('Sin base de datos: levanta docker compose');
    await fn(t);
  });

// Cada prueba usa su propio color para no depender del orden
const entrada = (color, cantidad, extra = {}) => ({ idPrenda, idSucursal: 1, talla: 'M', color, cantidad, ...extra });

async function filas(color) {
  const { rows } = await pool.query(
    'SELECT id, talla, color, cantidad FROM inventario_sucursal WHERE id_prenda = $1 AND lower(color) = lower($2)',
    [idPrenda, color]
  );
  return rows;
}

async function movimientos(idInventario) {
  const { rows } = await pool.query(
    `SELECT tipo_movimiento, cantidad_anterior, cantidad_nueva FROM historial_auditoria_inventario
     WHERE id_inventario = $1 ORDER BY id`,
    [idInventario]
  );
  return rows.map((m) => [m.tipo_movimiento, m.cantidad_anterior, m.cantidad_nueva]);
}

before(async () => {
  try {
    await pool.query('SELECT 1 FROM inventario_sucursal LIMIT 1');
    dbLista = true;
  } catch {
    dbLista = false;
  }
  if (!dbLista) return;
  const { rows } = await pool.query(
    `INSERT INTO prendas (codigo_barras, descripcion) VALUES ($1, 'Prenda de entradas') RETURNING id`,
    [`TEST-ENT-${Date.now()}`]
  );
  idPrenda = rows[0].id;
});

after(async () => {
  if (dbLista) {
    await pool.query(
      `DELETE FROM historial_auditoria_inventario
       WHERE id_inventario IN (SELECT id FROM inventario_sucursal WHERE id_prenda = $1)`,
      [idPrenda]
    );
    await pool.query('DELETE FROM inventario_sucursal WHERE id_prenda = $1', [idPrenda]);
    await pool.query('DELETE FROM prendas WHERE id = $1', [idPrenda]);
  }
  await pool.end();
});

describe('entradas de inventario', () => {
  conDb('si la existencia no existe la crea y queda como alta', async () => {
    const r = await servicio.sumarExistencia(admin, entrada('Rojo', 4));
    assert.deepEqual([r.cantidad_anterior, r.cantidad], [0, 4]);
    assert.deepEqual(await movimientos(r.id), [['alta', 0, 4]]);
  });

  conDb('suma a lo que ya hay y queda en la auditoria', async () => {
    await servicio.sumarExistencia(admin, entrada('Azul', 6));
    const r = await servicio.sumarExistencia(admin, entrada('Azul', 10));
    assert.deepEqual([r.cantidad_anterior, r.cantidad], [6, 16]);
    assert.deepEqual(await movimientos(r.id), [['alta', 0, 6], ['ajuste', 6, 16]]);
  });

  conDb('no duplica la fila por escribir la talla o el color con otras mayusculas', async () => {
    await servicio.sumarExistencia(admin, entrada('Verde', 2));
    const r = await servicio.sumarExistencia(admin, entrada('VERDE', 3, { talla: 'm' }));
    assert.deepEqual([r.talla, r.color, r.cantidad], ['M', 'Verde', 5]);
    assert.equal((await filas('verde')).length, 1);
  });

  conDb('varias entradas a la vez se acumulan, aunque la fila todavia no exista', async () => {
    await Promise.all(Array.from({ length: 8 }, () => servicio.sumarExistencia(admin, entrada('Negro', 1))));
    const actuales = await filas('Negro');
    assert.deepEqual(actuales.map((f) => f.cantidad), [8]);
  });

  conDb('una venta al mismo tiempo que una entrada no se pierde', async () => {
    const { id } = await servicio.sumarExistencia(admin, entrada('Gris', 5));
    await Promise.all([
      servicio.sumarExistencia(admin, entrada('Gris', 10)),
      servicio.vender(admin, { idInventario: id, cantidad: 1 }),
    ]);
    assert.equal((await filas('Gris'))[0].cantidad, 14);
  });

  conDb('el gerente solo suma en su sucursal', async () => {
    await servicio.sumarExistencia(gerente1, entrada('Blanco', 1));
    await assert.rejects(servicio.sumarExistencia(gerente1, entrada('Blanco', 1, { idSucursal: 2 })), (e) => e.status === 403);
  });

  conDb('una prenda o sucursal que no existe responde 404', async () => {
    await assert.rejects(servicio.sumarExistencia(admin, entrada('Rosa', 1, { idPrenda: 999999 })), (e) => e.status === 404);
    await assert.rejects(servicio.sumarExistencia(admin, entrada('Rosa', 1, { idSucursal: 999 })), (e) => e.status === 404);
  });
});
