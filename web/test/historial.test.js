// Pruebas del historial de movimientos (auditoría del inventario) sobre el repositorio simulado,
// que replica GET /inventario/{id}/historial: más reciente primero y solo para administradora y gerentes.
import { test, describe } from 'node:test';
import assert from 'node:assert/strict';

import { createMockRepository } from '../src/repositories/mockRepository.js';
import { filtrarMovimientos, resumenHistorial, textoCambio, textoMovimiento } from '../src/pages/historial.js';

const admin = { id: 1, nombre: 'Dueña Moda de Liz', rol: 'administrador', sucursalId: null };
const gerente = { id: 2, nombre: 'Gerente Huauchinango', rol: 'gerente', sucursalId: 1 };
const empleado = { id: 30, nombre: 'Vendedora', rol: 'empleado', sucursalId: 1 };
const mov = (tipo, anterior, nueva) => ({ tipo_movimiento: tipo, cantidad_anterior: anterior, cantidad_nueva: nueva });

describe('Historial · cómo se muestra', () => {
  test('el cambio lleva signo y el tipo un nombre legible', () => {
    assert.equal(textoCambio(mov('alta', 0, 5)), '+5');
    assert.equal(textoCambio(mov('venta', 5, 4)), '−1');
    assert.equal(textoCambio(mov('ajuste', 4, 4)), '0');
    assert.equal(textoMovimiento('traspaso'), 'Traspaso');
  });

  test('el resumen separa entradas, salidas y piezas vendidas', () => {
    const movs = [mov('alta', 0, 6), mov('venta', 6, 5), mov('venta', 5, 4), mov('traspaso', 4, 1), mov('ajuste', 1, 3)];
    assert.deepEqual(resumenHistorial(movs), { entradas: 8, salidas: 5, vendidas: 2, movimientos: 5 });
    assert.equal(filtrarMovimientos(movs, 'venta').length, 2);
    assert.equal(filtrarMovimientos(movs, '').length, 5);
  });
});

describe('Historial · repositorio simulado', () => {
  test('el movimiento más reciente termina en la cantidad actual de cada existencia', async () => {
    const repo = createMockRepository(admin);
    for (const f of await repo.listInventario({})) {
      const [ultimo] = await repo.historialInventario(f.id);
      assert.equal(ultimo.cantidad_nueva, f.cantidad, `existencia ${f.id}`);
    }
  });

  test('viene del más reciente al más antiguo y sin datos internos', async () => {
    const movs = await createMockRepository(admin).historialInventario(1);
    const fechas = movs.map((m) => m.timestamp);
    assert.deepEqual(fechas, [...fechas].sort().reverse());
    assert.ok(movs.every((m) => !('id_inventario' in m) && m.usuario));
  });

  test('un ajuste de la carga de inventario queda registrado con quién lo hizo', async () => {
    const repo = createMockRepository(gerente);
    const [f] = (await repo.listInventario({})).filter((x) => x.id_sucursal === 1);
    await repo.fijarExistencia({ idPrenda: f.id_prenda, idSucursal: 1, talla: f.talla, color: f.color, cantidad: f.cantidad + 4 });
    const [ultimo] = await repo.historialInventario(f.id);
    assert.equal(ultimo.tipo_movimiento, 'ajuste');
    assert.equal(ultimo.cantidad_anterior, f.cantidad);
    assert.equal(ultimo.cantidad_nueva, f.cantidad + 4);
    assert.equal(ultimo.usuario, 'Gerente Huauchinango');
  });

  test('el gerente no ve el historial de otra sucursal, igual que en la API', async () => {
    const ajena = (await createMockRepository(admin).listInventario({})).find((f) => f.id_sucursal !== 1);
    await assert.rejects(createMockRepository(gerente).historialInventario(ajena.id), { status: 403 });
    assert.ok((await createMockRepository(admin).historialInventario(ajena.id)).length > 0);
  });

  test('una existencia que no existe responde 404', async () => {
    await assert.rejects(createMockRepository(admin).historialInventario(999999), { status: 404 });
  });

  test('un empleado no puede ver el historial', async () => {
    await assert.rejects(createMockRepository(empleado).historialInventario(1), { status: 403 });
  });
});
