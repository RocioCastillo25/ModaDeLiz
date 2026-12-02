// Pruebas de los detalles de interfaz: filtros de existencias (stock bajo y agotadas por separado)
// y el texto de las temporadas (con acentos en pantalla, sin cambiar el valor guardado).
import { test, describe } from 'node:test';
import assert from 'node:assert/strict';

import { alternarEstado, filtrarExistencias, resumenExistencias } from '../src/pages/existencias.js';
import { TEMPORADAS, textoTemporada } from '../src/pages/temporadas.js';
import { createMockRepository } from '../src/repositories/mockRepository.js';

const fila = (id, cantidad, umbral = 2, extra = {}) => ({
  id, id_prenda: id, cantidad, umbral_alerta: umbral, codigo_barras: `750${id}`, descripcion: `Prenda ${id}`,
  talla: 'M', color: 'Rosa', ...extra,
});
const filas = [fila(1, 0), fila(2, 1), fila(3, 2), fila(4, 3), fila(5, 10, 2, { descripcion: 'Jeans tiro alto', color: 'Azul' })];

describe('Existencias · stock bajo y agotadas son filtros distintos', () => {
  test('el resumen cuenta por separado las bajas (1 a umbral) y las agotadas (0)', () => {
    assert.deepEqual(resumenExistencias(filas), { piezas: 16, prendas: 5, bajas: 2, agotadas: 1 });
  });

  test('cada filtro muestra solo lo suyo', () => {
    assert.deepEqual(filtrarExistencias(filas, { estado: 'bajo' }).map((f) => f.id), [2, 3]);
    assert.deepEqual(filtrarExistencias(filas, { estado: 'agotado' }).map((f) => f.id), [1]);
    assert.deepEqual(filtrarExistencias(filas, { estado: 'alerta' }).map((f) => f.id), [1, 2, 3]);
    assert.equal(filtrarExistencias(filas, {}).length, 5);
    assert.equal(filtrarExistencias(filas, { estado: 'desconocido' }).length, 5);
  });

  test('la búsqueda revisa código, prenda, talla y color, y se combina con el estado', () => {
    assert.deepEqual(filtrarExistencias(filas, { q: 'JEANS' }).map((f) => f.id), [5]);
    assert.deepEqual(filtrarExistencias(filas, { q: 'azul' }).map((f) => f.id), [5]);
    assert.deepEqual(filtrarExistencias(filas, { q: '7503' }).map((f) => f.id), [3]);
    assert.deepEqual(filtrarExistencias(filas, { q: 'rosa', estado: 'agotado' }).map((f) => f.id), [1]);
  });

  test('tocar una tarjeta pone su filtro; tocarla otra vez lo quita; tocar la otra cambia de filtro', () => {
    assert.equal(alternarEstado('', 'bajo'), 'bajo');
    assert.equal(alternarEstado('bajo', 'bajo'), '');
    assert.equal(alternarEstado('bajo', 'agotado'), 'agotado');
  });

  test('con los datos del modo demo, las cifras cuadran con los filtros', async () => {
    const todas = await createMockRepository({ id: 1, rol: 'administrador', sucursalId: null }).listInventario({});
    const r = resumenExistencias(todas);
    assert.equal(filtrarExistencias(todas, { estado: 'bajo' }).length, r.bajas);
    assert.equal(filtrarExistencias(todas, { estado: 'agotado' }).length, r.agotadas);
    assert.equal(filtrarExistencias(todas, { estado: 'alerta' }).length, r.bajas + r.agotadas);
  });
});

describe('Temporadas · acentos en pantalla', () => {
  test('se muestran con acentos y se guardan como en la base', () => {
    assert.equal(textoTemporada('Otono-Invierno'), 'Otoño-Invierno');
    assert.equal(textoTemporada('Todo el anio'), 'Todo el año');
    assert.deepEqual(TEMPORADAS.map((t) => t.valor), ['Primavera-Verano', 'Otono-Invierno', 'Todo el anio']);
  });

  test('un valor desconocido se muestra tal cual y uno vacío como guion', () => {
    assert.equal(textoTemporada('Navidad'), 'Navidad');
    assert.equal(textoTemporada(null), '—');
    assert.equal(textoTemporada(''), '—');
  });
});
