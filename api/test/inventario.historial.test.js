// Pruebas de integracion del historial de una existencia contra PostgreSQL real.
// Requisitos: `docker compose up -d` corriendo. Si no hay base, las pruebas se omiten.
// Ejecutar desde api/:  npm test
const { test, before, after, describe } = require('node:test');
const assert = require('node:assert/strict');
const { pool } = require('../src/db/pool');
const servicio = require('../src/services/inventarioService');

let dbLista = false;
let idPrenda;
const existencias = {}; // una existencia propia de esta prueba en la sucursal 1 y otra en la 2

const admin = { id: 1, rol: 'administrador', sucursalId: null };
const gerente1 = { id: 2, rol: 'gerente', sucursalId: 1 };

const conDb = (nombre, fn) =>
  test(nombre, async (t) => {
    if (!dbLista) return t.skip('Sin base de datos: levanta docker compose');
    await fn(t);
  });

async function existencia(idSucursal) {
  const { rows } = await pool.query(
    `INSERT INTO inventario_sucursal (id_prenda, id_sucursal, talla, color, cantidad)
     VALUES ($1, $2, 'U', 'Prueba', 4) RETURNING id`,
    [idPrenda, idSucursal]
  );
  await pool.query(
    `INSERT INTO historial_auditoria_inventario (id_inventario, tipo_movimiento, cantidad_anterior, cantidad_nueva)
     VALUES ($1, 'alta', 0, 4)`,
    [rows[0].id]
  );
  return rows[0].id;
}

before(async () => {
  try {
    await pool.query('SELECT 1 FROM historial_auditoria_inventario LIMIT 1');
    dbLista = true;
  } catch {
    dbLista = false;
  }
  if (!dbLista) return;
  const { rows } = await pool.query(
    `INSERT INTO prendas (codigo_barras, descripcion) VALUES ($1, 'Prenda de historial') RETURNING id`,
    [`TEST-HIS-${Date.now()}`]
  );
  idPrenda = rows[0].id;
  existencias.sucursal1 = await existencia(1);
  existencias.sucursal2 = await existencia(2);
});

after(async () => {
  if (dbLista) {
    const ids = [existencias.sucursal1, existencias.sucursal2];
    await pool.query('DELETE FROM historial_auditoria_inventario WHERE id_inventario = ANY($1)', [ids]);
    await pool.query('DELETE FROM inventario_sucursal WHERE id = ANY($1)', [ids]);
    await pool.query('DELETE FROM prendas WHERE id = $1', [idPrenda]);
  }
  await pool.end();
});

describe('historial de una existencia', () => {
  conDb('el gerente ve el de su sucursal', async () => {
    const movimientos = await servicio.historial(gerente1, existencias.sucursal1);
    assert.deepEqual(movimientos.map((m) => m.tipo_movimiento), ['alta']);
  });

  conDb('el gerente no puede ver el de otra sucursal', async () => {
    await assert.rejects(servicio.historial(gerente1, existencias.sucursal2), (e) => e.status === 403);
  });

  conDb('la administradora ve el de cualquier sucursal', async () => {
    assert.equal((await servicio.historial(admin, existencias.sucursal2)).length, 1);
  });

  conDb('una existencia que no existe responde 404', async () => {
    await assert.rejects(servicio.historial(admin, 999999), (e) => e.status === 404);
  });
});
