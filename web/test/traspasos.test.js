// WEB-03 · Mesa de control de traspasos (RF-11). Las reglas de la web replican las de la API
// (api/src/domain/traspasos.js); la API sigue siendo quien decide. Se ejecutan con `npm test`.
import { test, describe } from 'node:test';
import assert from 'node:assert/strict';

import {
  accionesDisponibles, puedeCambiarEstado, totalPiezas, quienSigue, TEXTO_ESTADO,
  estadoParaApi, filtrarPorVista,
} from '../src/pages/traspasos.js';
import { createMockRepository } from '../src/repositories/mockRepository.js';
import { createHttpClient } from '../src/api/httpClient.js';

const admin = { id: 1, nombre: 'Dueña', rol: 'administrador', sucursalId: null };
const gerenteHua = { id: 2, nombre: 'Gerente Huauchinango', rol: 'gerente', sucursalId: 1 };
const gerenteZac = { id: 5, nombre: 'Gerente Zacatlán', rol: 'gerente', sucursalId: 2 };
const gerenteChig = { id: 6, nombre: 'Gerente Chignahuapan', rol: 'gerente', sucursalId: 3 };
const empleado = { id: 3, nombre: 'Empleado', rol: 'empleado', sucursalId: 2 };

// Huauchinango (1) surte a Zacatlán (2); la pidió el empleado 3
const traspaso = (extra = {}) => ({
  id: 10, id_sucursal_origen: 1, id_sucursal_destino: 2, usuario_solicita: 3, estado: 'SOLICITADO',
  sucursal_origen: 'Huauchinango', sucursal_destino: 'Zacatlan',
  detalle: [{ id_prenda: 1, talla: 'M', color: 'Blanco', cantidad: 2 }, { id_prenda: 2, talla: '28', color: 'Azul', cantidad: 1 }],
  ...extra,
});
const estados = (usuario, t) => accionesDisponibles(usuario, t).map((a) => a.estado);

describe('Acciones disponibles según el rol y la sucursal', () => {
  test('el gerente de la sucursal de origen aprueba o rechaza una solicitud', () => {
    assert.deepEqual(estados(gerenteHua, traspaso()), ['APROBADO', 'RECHAZADO']);
  });

  test('el gerente de la sucursal de destino también puede decidir', () => {
    assert.deepEqual(estados(gerenteZac, traspaso()), ['APROBADO', 'RECHAZADO']);
  });

  test('un gerente ajeno al traspaso no ve ninguna acción', () => {
    for (const estado of ['SOLICITADO', 'APROBADO', 'EN_CAMINO']) {
      assert.deepEqual(estados(gerenteChig, traspaso({ estado })), []);
    }
  });

  test('nadie aprueba ni rechaza su propia solicitud, ni siquiera la administradora', () => {
    assert.deepEqual(estados(gerenteZac, traspaso({ usuario_solicita: gerenteZac.id })), []);
    assert.deepEqual(estados(admin, traspaso({ usuario_solicita: admin.id })), []);
    assert.equal(puedeCambiarEstado(admin, traspaso({ usuario_solicita: admin.id }), 'APROBADO'), false);
  });

  test('la administradora decide cualquier solicitud ajena', () => {
    assert.deepEqual(estados(admin, traspaso({ id_sucursal_origen: 4, id_sucursal_destino: 5 })), ['APROBADO', 'RECHAZADO']);
  });

  test('un traspaso aprobado lo envía la sucursal de origen, no la de destino', () => {
    const aprobado = traspaso({ estado: 'APROBADO' });
    assert.deepEqual(estados(gerenteHua, aprobado), ['EN_CAMINO']);
    assert.deepEqual(estados(admin, aprobado), ['EN_CAMINO']);
    assert.deepEqual(estados(gerenteZac, aprobado), []);
  });

  test('un traspaso en camino lo recibe la sucursal de destino, no la de origen', () => {
    const enCamino = traspaso({ estado: 'EN_CAMINO' });
    assert.deepEqual(estados(gerenteZac, enCamino), ['RECIBIDO']);
    assert.deepEqual(estados(admin, enCamino), ['RECIBIDO']);
    assert.deepEqual(estados(gerenteHua, enCamino), []);
  });

  test('rechazado y recibido son finales: ya no hay acciones', () => {
    for (const estado of ['RECHAZADO', 'RECIBIDO']) {
      assert.deepEqual(estados(admin, traspaso({ estado })), []);
      assert.deepEqual(estados(gerenteHua, traspaso({ estado })), []);
    }
  });

  test('el empleado nunca cambia el estado', () => {
    for (const estado of ['SOLICITADO', 'APROBADO', 'EN_CAMINO']) {
      assert.deepEqual(estados(empleado, traspaso({ estado })), []);
    }
  });

  test('rechazar y recibir piden confirmación; aprobar y enviar no', () => {
    const pide = (usuario, t) => Object.fromEntries(accionesDisponibles(usuario, t).map((a) => [a.estado, a.confirmar]));
    assert.deepEqual(pide(gerenteHua, traspaso()), { APROBADO: false, RECHAZADO: true });
    assert.deepEqual(pide(gerenteHua, traspaso({ estado: 'APROBADO' })), { EN_CAMINO: false });
    assert.deepEqual(pide(gerenteZac, traspaso({ estado: 'EN_CAMINO' })), { RECIBIDO: true });
  });

  test('cada acción trae su texto en español', () => {
    assert.deepEqual(accionesDisponibles(gerenteHua, traspaso()).map((a) => a.texto), ['Aprobar', 'Rechazar']);
    assert.equal(accionesDisponibles(gerenteHua, traspaso({ estado: 'APROBADO' }))[0].texto, 'Marcar en camino');
    assert.equal(accionesDisponibles(gerenteZac, traspaso({ estado: 'EN_CAMINO' }))[0].texto, 'Marcar recibido');
  });
});

describe('Resumen del traspaso', () => {
  test('suma las piezas de todas las prendas', () => {
    assert.equal(totalPiezas(traspaso()), 3);
    assert.equal(totalPiezas({ detalle: [] }), 0);
  });

  test('dice quién sigue en cada etapa', () => {
    assert.match(quienSigue(traspaso()), /aprobaci[oó]n/i);
    assert.match(quienSigue(traspaso({ estado: 'APROBADO' })), /Huauchinango/);
    assert.match(quienSigue(traspaso({ estado: 'EN_CAMINO' })), /Zacatlan/);
    assert.equal(quienSigue(traspaso({ estado: 'RECIBIDO' })), null);
    assert.equal(quienSigue(traspaso({ estado: 'RECHAZADO' })), null);
  });

  test('todos los estados tienen texto', () => {
    assert.deepEqual(Object.keys(TEXTO_ESTADO), ['SOLICITADO', 'APROBADO', 'RECHAZADO', 'EN_CAMINO', 'RECIBIDO']);
  });
});

describe('Traspasos en los datos simulados (modo demo)', () => {
  const existencia = async (repo, prendaId, sucursalId, talla, color) =>
    (await repo.listInventario({ prendaId, sucursalId })).find((i) => i.talla === talla && i.color === color)?.cantidad ?? 0;

  test('la administradora ve todos y hay uno de cada estado para probar', async () => {
    const todos = await createMockRepository(admin).listTraspasos();
    assert.deepEqual([...new Set(todos.map((t) => t.estado))].sort(), ['APROBADO', 'EN_CAMINO', 'RECHAZADO', 'RECIBIDO', 'SOLICITADO']);
  });

  test('el gerente solo ve los de su sucursal, como origen o como destino', async () => {
    const suyos = await createMockRepository(gerenteHua).listTraspasos();
    assert.ok(suyos.length > 0);
    assert.ok(suyos.every((t) => t.id_sucursal_origen === 1 || t.id_sucursal_destino === 1));
    const ajenos = await createMockRepository(gerenteChig).listTraspasos();
    assert.ok(ajenos.every((t) => t.id_sucursal_origen === 3 || t.id_sucursal_destino === 3));
  });

  test('se filtra por estado y salen primero los más recientes', async () => {
    const repo = createMockRepository(admin);
    const solicitados = await repo.listTraspasos({ estado: 'SOLICITADO' });
    assert.ok(solicitados.length > 0 && solicitados.every((t) => t.estado === 'SOLICITADO'));
    const todos = await repo.listTraspasos();
    const fechas = todos.map((t) => t.fecha_solicitud);
    assert.deepEqual(fechas, [...fechas].sort().reverse());
  });

  test('un gerente no consulta el detalle de un traspaso ajeno', async () => {
    const repo = createMockRepository(gerenteChig);
    const ajeno = (await createMockRepository(admin).listTraspasos())
      .find((t) => t.id_sucursal_origen !== 3 && t.id_sucursal_destino !== 3);
    await assert.rejects(repo.getTraspaso(ajeno.id), { status: 403 });
    await assert.rejects(repo.getTraspaso(99999), { status: 404 });
  });

  test('el flujo completo aprueba, envía y recibe, y solo al recibir se mueve el stock', async () => {
    // La solicitud del empleado de Zacatlán: Huauchinango la surte y Zacatlán la recibe
    const solicitado = (await createMockRepository(admin).listTraspasos({ estado: 'SOLICITADO' }))
      .find((t) => t.usuario_solicita === empleado.id);
    const { id_prenda, talla, color, cantidad } = solicitado.detalle[0];
    const origen = solicitado.id_sucursal_origen;
    const destino = solicitado.id_sucursal_destino;
    const antesOrigen = await existencia(createMockRepository(admin), id_prenda, origen, talla, color);
    const antesDestino = await existencia(createMockRepository(admin), id_prenda, destino, talla, color);

    const repo = createMockRepository(admin);
    const gerenteOrigen = createMockRepository({ ...gerenteHua, sucursalId: origen });
    const gerenteDestino = createMockRepository({ ...gerenteZac, sucursalId: destino });

    const aprobado = await gerenteOrigen.cambiarEstadoTraspaso(solicitado.id, 'APROBADO');
    assert.equal(aprobado.estado, 'APROBADO');
    assert.equal(aprobado.usuario_aprueba, gerenteHua.id);
    const enCamino = await gerenteOrigen.cambiarEstadoTraspaso(solicitado.id, 'EN_CAMINO');
    assert.equal(enCamino.estado, 'EN_CAMINO');
    assert.equal(await existencia(repo, id_prenda, origen, talla, color), antesOrigen, 'en camino todavía no mueve stock');

    const recibido = await gerenteDestino.cambiarEstadoTraspaso(solicitado.id, 'RECIBIDO');
    assert.equal(recibido.estado, 'RECIBIDO');
    assert.equal(await existencia(repo, id_prenda, origen, talla, color), antesOrigen - cantidad);
    assert.equal(await existencia(repo, id_prenda, destino, talla, color), antesDestino + cantidad);
  });

  test('no se salta etapas ni cambia de estado sin permiso', async () => {
    const [solicitado] = await createMockRepository(admin).listTraspasos({ estado: 'SOLICITADO' });
    const repo = createMockRepository(admin);
    await assert.rejects(repo.cambiarEstadoTraspaso(solicitado.id, 'RECIBIDO'), { status: 409, code: 'TRANSICION_NO_PERMITIDA' });
    await assert.rejects(createMockRepository(empleado).cambiarEstadoTraspaso(solicitado.id, 'APROBADO'), { status: 403 });
    await assert.rejects(repo.cambiarEstadoTraspaso(99999, 'APROBADO'), { status: 404 });
  });

  test('al recibir, si el origen ya no tiene las piezas, avisa y no cambia el estado', async () => {
    const repo = createMockRepository(admin);
    const [enCamino] = await repo.listTraspasos({ estado: 'EN_CAMINO' });
    const { id_prenda, talla, color } = enCamino.detalle[0];
    await repo.fijarExistencia({ idPrenda: id_prenda, idSucursal: enCamino.id_sucursal_origen, talla, color, cantidad: 0 });
    await assert.rejects(repo.cambiarEstadoTraspaso(enCamino.id, 'RECIBIDO'), { status: 409, code: 'STOCK_INSUFICIENTE' });
    assert.equal((await repo.getTraspaso(enCamino.id)).estado, 'EN_CAMINO');
  });
});

describe('Cliente HTTP: cambio de estado con PATCH', () => {
  test('envía PATCH con el cuerpo en JSON y el token', async () => {
    const llamadas = [];
    const fetchOriginal = globalThis.fetch;
    globalThis.fetch = async (url, opciones) => {
      llamadas.push({ url, ...opciones });
      return { ok: true, status: 200, json: async () => ({ id: 7, estado: 'APROBADO' }) };
    };
    try {
      const http = createHttpClient({ baseUrl: 'http://api/api/v1', getToken: async () => 'tok' });
      const respuesta = await http.patch('/traspasos/7/estado', { estado: 'APROBADO' });
      assert.deepEqual(respuesta, { id: 7, estado: 'APROBADO' });
      assert.equal(llamadas[0].url, 'http://api/api/v1/traspasos/7/estado');
      assert.equal(llamadas[0].method, 'PATCH');
      assert.equal(llamadas[0].body, JSON.stringify({ estado: 'APROBADO' }));
      assert.equal(llamadas[0].headers.Authorization, 'Bearer tok');
    } finally {
      globalThis.fetch = fetchOriginal;
    }
  });
});

describe('Vistas del filtro de estado (cifras del inicio)', () => {
  const lista = [
    traspaso({ id: 1, estado: 'SOLICITADO' }),
    traspaso({ id: 2, estado: 'APROBADO' }),
    traspaso({ id: 3, estado: 'EN_CAMINO' }),
    traspaso({ id: 4, estado: 'RECIBIDO' }),
    traspaso({ id: 5, estado: 'RECHAZADO' }),
  ];
  const ids = (l) => l.map((t) => t.id);

  test('"accion" deja solo los que esperan una acción de esa persona', () => {
    // Origen: decide el 1 y envía el 2. Destino: también puede decidir el 1 y recibe el 3.
    assert.deepEqual(ids(filtrarPorVista(gerenteHua, lista, 'accion')), [1, 2]);
    assert.deepEqual(ids(filtrarPorVista(gerenteZac, lista, 'accion')), [1, 3]);
    // Chignahuapan no participa en ninguno
    assert.deepEqual(ids(filtrarPorVista(gerenteChig, lista, 'accion')), []);
  });

  test('"abiertos" deja los que no terminan, sin importar quién sigue', () => {
    assert.deepEqual(ids(filtrarPorVista(gerenteZac, lista, 'abiertos')), [1, 2, 3]);
  });

  test('un estado normal o vacío no filtra en la página', () => {
    assert.equal(filtrarPorVista(admin, lista, '').length, 5);
    assert.equal(filtrarPorVista(admin, lista, 'RECIBIDO').length, 5);
  });

  test('a la API solo se le manda un estado real; las vistas piden todos', () => {
    assert.equal(estadoParaApi('accion'), '');
    assert.equal(estadoParaApi('abiertos'), '');
    assert.equal(estadoParaApi('EN_CAMINO'), 'EN_CAMINO');
    assert.equal(estadoParaApi(''), '');
  });
});
