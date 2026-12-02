// Pruebas de la página de inicio: saludo y resumen de lo que hay que atender, con los datos del modo demo.
import { test, describe } from 'node:test';
import assert from 'node:assert/strict';

import { createMockRepository } from '../src/repositories/mockRepository.js';
import { primerNombre, queToca, resumenInicio, saludo } from '../src/pages/inicio.js';

const admin = { id: 1, nombre: 'Dueña Moda de Liz', rol: 'administrador', sucursalId: null };
const gerente = { id: 2, nombre: 'Gerente Huauchinango', rol: 'gerente', sucursalId: 1 };

describe('Inicio · saludo', () => {
  test('cambia según la hora', () => {
    assert.equal(saludo(new Date(2026, 11, 2, 9)), 'Buenos días');
    assert.equal(saludo(new Date(2026, 11, 2, 15)), 'Buenas tardes');
    assert.equal(saludo(new Date(2026, 11, 2, 21)), 'Buenas noches');
  });

  test('usa el primer nombre', () => {
    assert.equal(primerNombre('Dueña Moda de Liz'), 'Dueña');
    assert.equal(primerNombre('  Ana  López '), 'Ana');
    assert.equal(primerNombre(''), '');
  });
});

describe('Inicio · resumen', () => {
  const t = (id, estado, fecha, extra = {}) => ({
    id, estado, fecha_solicitud: fecha, id_sucursal_origen: 1, id_sucursal_destino: 2, usuario_solicita: 50, detalle: [], ...extra,
  });

  test('los traspasos por atender van del más antiguo al más nuevo; los cerrados no cuentan', () => {
    const r = resumenInicio({
      usuario: gerente,
      traspasos: [t(1, 'SOLICITADO', '2026-12-02'), t(2, 'SOLICITADO', '2026-11-30'), t(3, 'RECIBIDO', '2026-11-01'),
        t(4, 'SOLICITADO', '2026-11-29', { id_sucursal_origen: 3, id_sucursal_destino: 4 })],
    });
    assert.deepEqual(r.porAtender.map((x) => x.id), [2, 1]);
    assert.deepEqual(r.enCurso.map((x) => x.id), [1, 2, 4]);
  });

  test('dice qué acción espera cada traspaso', () => {
    assert.equal(queToca(gerente, t(1, 'SOLICITADO', '2026-12-02')), 'Aprobar o rechazar');
    assert.equal(queToca(gerente, t(1, 'APROBADO', '2026-12-02')), 'Marcar en camino');
    assert.equal(queToca(gerente, t(1, 'RECIBIDO', '2026-12-02')), '');
  });

  test('las agotadas van primero en la lista corta', () => {
    const f = (id, cantidad, descripcion) => ({ id, cantidad, umbral_alerta: 2, descripcion });
    const r = resumenInicio({ usuario: admin, inventario: [f(1, 2, 'B'), f(2, 0, 'Z'), f(3, 9, 'A'), f(4, 1, 'A')] });
    assert.deepEqual(r.criticas.map((x) => x.id), [2, 4, 1]);
    assert.equal(r.agotadas.length, 1);
    assert.equal(r.bajas.length, 2);
  });

  test('con el modo demo, el gerente solo ve lo de su sucursal', async () => {
    const repo = createMockRepository(gerente);
    const r = resumenInicio({
      usuario: gerente, traspasos: await repo.listTraspasos({}), inventario: await repo.listInventario({ sucursalId: 1 }),
    });
    assert.ok(r.porAtender.length > 0);
    assert.ok(r.criticas.every((x) => x.id_sucursal === 1));
  });
});
