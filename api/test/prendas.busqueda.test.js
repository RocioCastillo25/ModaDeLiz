// Pruebas de integracion de la busqueda de prendas contra PostgreSQL real (RF-03).
// Requisitos: `docker compose up -d` corriendo. Si no hay base, las pruebas se omiten.
// Ejecutar desde api/:  npm test
const { test, before, after, describe } = require('node:test');
const assert = require('node:assert/strict');
const { pool } = require('../src/db/pool');
const prendas = require('../src/services/prendasService');

let dbLista = false;
let prendaId;
const marca = `PRUEBA-TALLA-${Date.now()}`;   // aisla la prenda de prueba del resto del catalogo

const conDb = (nombre, fn) =>
  test(nombre, async (t) => {
    if (!dbLista) return t.skip('Sin base de datos: levanta docker compose');
    await fn(t);
  });

const encontradas = async (filtros) => (await prendas.buscar({ q: marca, ...filtros })).map((p) => p.id);

before(async () => {
  try {
    await pool.query('SELECT 1 FROM inventario_sucursal LIMIT 1');
    dbLista = true;
  } catch {
    return;
  }
  const { rows } = await pool.query(
    `INSERT INTO prendas (codigo_barras, descripcion, marca) VALUES ($1, 'PRENDA DE PRUEBA TALLAS', $1) RETURNING id`,
    [marca]
  );
  prendaId = rows[0].id;
  // 'M' en la sucursal 1 y 'ch' (capturada en minusculas) en la sucursal 2
  await pool.query(
    `INSERT INTO inventario_sucursal (id_prenda, id_sucursal, talla, color, cantidad)
     VALUES ($1, 1, 'M', 'Rojo', 1), ($1, 2, 'ch', 'Rojo', 1)`,
    [prendaId]
  );
});

after(async () => {
  if (dbLista && prendaId) {
    await pool.query('DELETE FROM inventario_sucursal WHERE id_prenda = $1', [prendaId]);
    await pool.query('DELETE FROM prendas WHERE id = $1', [prendaId]);
  }
  await pool.end();
});

describe('busqueda por talla', () => {
  conDb('encuentra la talla escrita igual que en el inventario', async () => {
    assert.deepEqual(await encontradas({ talla: 'M' }), [prendaId]);
  });

  conDb('ignora mayusculas: "m" encuentra "M"', async () => {
    assert.deepEqual(await encontradas({ talla: 'm' }), [prendaId]);
  });

  conDb('ignora mayusculas tambien si el inventario quedo en minusculas', async () => {
    assert.deepEqual(await encontradas({ talla: 'CH' }), [prendaId]);
  });

  conDb('compara la talla completa, no una parte', async () => {
    assert.deepEqual(await encontradas({ talla: 'C' }), []);
    assert.deepEqual(await encontradas({ talla: '%' }), []);
  });

  conDb('la talla y la sucursal deben cumplirse en el mismo registro', async () => {
    assert.deepEqual(await encontradas({ talla: 'm', sucursalId: 1 }), [prendaId]);
    assert.deepEqual(await encontradas({ talla: 'm', sucursalId: 2 }), []);
  });
});
