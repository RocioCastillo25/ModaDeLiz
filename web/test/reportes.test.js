// WEB-05 · Reportes (RF-14, RF-15) y aviso de stock bajo (RF-13). Las reglas de la web replican las de la API
// (api/src/services/reportesService.js); la API sigue siendo quien decide. Se ejecutan con `npm test`.
import { test, describe } from 'node:test';
import assert from 'node:assert/strict';

import { reportesPara, validarPeriodo, periodoTexto, resumenStockBajo, textoAlertaStock } from '../src/pages/reportes.js';
import { createMockRepository } from '../src/repositories/mockRepository.js';
import { createHttpClient } from '../src/api/httpClient.js';

const admin = { id: 1, nombre: 'Dueña', rol: 'administrador', sucursalId: null };
const gerenteHua = { id: 2, nombre: 'Gerente Huauchinango', rol: 'gerente', sucursalId: 1 };
const empleado = { id: 3, nombre: 'Empleado', rol: 'empleado', sucursalId: 2 };

const claves = (rol) => reportesPara(rol).map((r) => r.clave);
const rechaza = (promesa, status) => assert.rejects(promesa, (e) => e.status === status);

describe('Qué reportes ve cada rol', () => {
  test('la administradora ve los tres, incluido lo más vendido', () => {
    assert.deepEqual(claves('administrador'), ['existencias', 'mas-vendidos', 'stock-bajo']);
  });

  test('el gerente no ve lo más vendido: es información de toda la cadena', () => {
    assert.deepEqual(claves('gerente'), ['existencias', 'stock-bajo']);
  });

  test('el empleado y un rol desconocido no ven reportes', () => {
    assert.deepEqual(claves('empleado'), []);
    assert.deepEqual(claves(undefined), []);
  });
});

describe('Periodo del reporte de más vendidos', () => {
  test('acepta el periodo vacío, solo desde, solo hasta o un solo día', () => {
    assert.equal(validarPeriodo({}), null);
    assert.equal(validarPeriodo({ desde: '2026-11-01' }), null);
    assert.equal(validarPeriodo({ hasta: '2026-11-30' }), null);
    assert.equal(validarPeriodo({ desde: '2026-11-15', hasta: '2026-11-15' }), null);
  });

  test('rechaza un "desde" posterior al "hasta"', () => {
    assert.match(validarPeriodo({ desde: '2026-11-30', hasta: '2026-11-01' }), /posterior/i);
  });

  test('rechaza una fecha que no existe en el calendario', () => {
    assert.match(validarPeriodo({ desde: '2026-02-30' }), /fecha/i);
  });

  test('describe el periodo con palabras', () => {
    assert.equal(periodoTexto({}), 'Todo el historial');
    assert.equal(periodoTexto({ desde: '2026-11-01', hasta: '2026-11-30' }), 'Del 2026-11-01 al 2026-11-30');
    assert.equal(periodoTexto({ desde: '2026-11-01' }), 'Desde el 2026-11-01');
    assert.equal(periodoTexto({ hasta: '2026-11-30' }), 'Hasta el 2026-11-30');
  });
});

describe('Resumen de stock bajo', () => {
  test('separa las agotadas de las que solo están bajas', () => {
    const items = [{ cantidad: 0 }, { cantidad: 1 }, { cantidad: 2 }, { cantidad: 0 }];
    assert.deepEqual(resumenStockBajo(items), { total: 4, agotadas: 2, bajas: 2 });
  });

  test('sin registros todo es cero', () => {
    assert.deepEqual(resumenStockBajo([]), { total: 0, agotadas: 0, bajas: 0 });
  });
});

describe('Texto de la alerta de stock bajo en la barra', () => {
  const texto = (...cantidades) => textoAlertaStock(resumenStockBajo(cantidades.map((cantidad) => ({ cantidad }))));

  test('no cuenta las agotadas dentro de «stock bajo», igual que el inicio', () => {
    assert.equal(texto(1, 2, 1, 2, 0), '4 con stock bajo, 1 agotada(s)');
  });

  test('sin agotadas solo habla del stock bajo', () => {
    assert.equal(texto(1, 2), '2 con stock bajo');
  });

  test('con solo agotadas no dice «0 con stock bajo»', () => {
    assert.equal(texto(0, 0), '2 agotada(s)');
  });

  test('sin nada que avisar no hay texto', () => {
    assert.equal(texto(), '');
  });
});

describe('Reportes en los datos simulados (modo demo)', () => {
  test('existencias: la administradora ve las 5 sucursales y solo piezas con existencia', async () => {
    const r = await createMockRepository(admin).reporteExistencias();
    assert.equal(r.sucursales.length, 5);
    assert.ok(r.generado_en);
    for (const s of r.sucursales) {
      assert.equal(s.piezas, s.detalle.reduce((n, d) => n + d.cantidad, 0));
      assert.equal(s.productos_distintos, new Set(s.detalle.map((d) => d.id_prenda)).size);
      assert.ok(s.detalle.every((d) => d.cantidad > 0), 'una fila agotada no cuenta como existencia');
    }
    // Chignahuapan tiene una blusa agotada y un suéter con 5 piezas: solo cuenta el suéter
    const chig = r.sucursales.find((s) => s.id_sucursal === 3);
    assert.deepEqual([chig.productos_distintos, chig.piezas, chig.detalle.length], [1, 5, 1]);
  });

  test('existencias: una sucursal sin piezas aparece en cero, no desaparece', async () => {
    const r = await createMockRepository(admin).reporteExistencias({ sucursalId: 3 });
    assert.equal(r.sucursales.length, 1);
    assert.equal(r.sucursales[0].sucursal, 'Chignahuapan');
  });

  test('existencias: el gerente solo obtiene su sucursal y no puede pedir otra', async () => {
    const repo = createMockRepository(gerenteHua);
    const r = await repo.reporteExistencias();
    assert.deepEqual(r.sucursales.map((s) => s.id_sucursal), [1]);
    await rechaza(repo.reporteExistencias({ sucursalId: 2 }), 403);
    assert.equal((await repo.reporteExistencias({ sucursalId: 1 })).sucursales.length, 1);
  });

  test('el empleado no consulta ningún reporte', async () => {
    const repo = createMockRepository(empleado);
    await rechaza(repo.reporteExistencias(), 403);
    await rechaza(repo.reporteStockBajo(), 403);
    await rechaza(repo.reporteMasVendidos(), 403);
  });

  test('stock bajo: incluye lo agotado y nada por encima del umbral', async () => {
    const r = await createMockRepository(admin).reporteStockBajo();
    assert.ok(r.items.length > 0);
    assert.ok(r.items.every((i) => i.cantidad <= i.umbral_alerta));
    assert.ok(r.items.some((i) => i.cantidad === 0), 'la blusa agotada de Chignahuapan debe salir');
  });

  test('stock bajo: el gerente solo ve su sucursal', async () => {
    const repo = createMockRepository(gerenteHua);
    const r = await repo.reporteStockBajo();
    assert.ok(r.items.length > 0);
    assert.ok(r.items.every((i) => i.id_sucursal === 1));
    await rechaza(repo.reporteStockBajo({ sucursalId: 4 }), 403);
  });

  test('más vendidos: solo la administradora', async () => {
    await rechaza(createMockRepository(gerenteHua).reporteMasVendidos(), 403);
  });

  test('más vendidos: ordena de mayor a menor y por defecto trae 10 como máximo', async () => {
    const r = await createMockRepository(admin).reporteMasVendidos();
    assert.ok(r.items.length > 0 && r.items.length <= 10);
    const piezas = r.items.map((i) => i.piezas_vendidas);
    assert.deepEqual(piezas, [...piezas].sort((a, b) => b - a));
    assert.equal(r.desde, null);
    assert.equal(r.hasta, null);
    // Sin filtro de sucursal se suma toda la cadena
    assert.ok(r.items.every((i) => i.id_sucursal === null && i.sucursal === null));
  });

  test('más vendidos: respeta el límite y el filtro de sucursal', async () => {
    const repo = createMockRepository(admin);
    assert.equal((await repo.reporteMasVendidos({ limite: 1 })).items.length, 1);
    const r = await repo.reporteMasVendidos({ sucursalId: 1 });
    assert.ok(r.items.length > 0);
    assert.ok(r.items.every((i) => i.id_sucursal === 1 && i.sucursal === 'Huauchinango'));
  });

  test('más vendidos: el periodo recorta las ventas y uno vacío da una lista vacía', async () => {
    const repo = createMockRepository(admin);
    const todo = await repo.reporteMasVendidos({ limite: 100 });
    const recortado = await repo.reporteMasVendidos({ desde: '2026-11-20', hasta: '2026-11-25', limite: 100 });
    const suma = (r) => r.items.reduce((n, i) => n + i.piezas_vendidas, 0);
    assert.ok(suma(recortado) > 0 && suma(recortado) < suma(todo));
    assert.deepEqual((await repo.reporteMasVendidos({ desde: '2030-01-01' })).items, []);
  });

  test('más vendidos: un periodo al revés responde 400 con el motivo', async () => {
    await assert.rejects(
      createMockRepository(admin).reporteMasVendidos({ desde: '2026-11-30', hasta: '2026-11-01' }),
      (e) => e.status === 400 && /posterior/i.test(e.message),
    );
  });

  test('un cambio de existencia se refleja en existencias y en stock bajo', async () => {
    const repo = createMockRepository(admin);
    await repo.fijarExistencia({ idPrenda: 4, idSucursal: 3, talla: 'M', color: 'Gris', cantidad: 0 });
    const existencias = await repo.reporteExistencias({ sucursalId: 3 });
    assert.deepEqual([existencias.sucursales[0].piezas, existencias.sucursales[0].detalle.length], [0, 0]);
    const bajos = await repo.reporteStockBajo({ sucursalId: 3 });
    assert.ok(bajos.items.some((i) => i.id_prenda === 4 && i.cantidad === 0));
  });

  test('descargar: entrega un archivo con nombre y contenido, y respeta los permisos', async () => {
    const archivo = await createMockRepository(admin).descargarReporte('existencias', {}, 'pdf');
    assert.match(archivo.nombre, /^existencias-\d{4}-\d{2}-\d{2}\./);
    assert.ok(archivo.blob.size > 0);
    await rechaza(createMockRepository(gerenteHua).descargarReporte('mas-vendidos', {}, 'xlsx'), 403);
  });
});

describe('Cliente HTTP: descarga de archivos', () => {
  const respuesta = (extra = {}) => ({
    ok: true, status: 200,
    headers: { get: (n) => (n.toLowerCase() === 'content-disposition' ? 'attachment; filename="existencias-2026-11-30.pdf"' : null) },
    blob: async () => new Blob(['%PDF-1.4']),
    json: async () => { throw new Error('no es JSON'); },
    ...extra,
  });

  test('pide el archivo con el token y devuelve el nombre que manda la API', async () => {
    const original = globalThis.fetch;
    let llamada;
    globalThis.fetch = async (url, opciones) => { llamada = { url, opciones }; return respuesta(); };
    try {
      const http = createHttpClient({ baseUrl: 'http://api.prueba/api/v1', getToken: async () => 'tok-123' });
      const archivo = await http.descargar('/reportes/existencias?formato=pdf');
      assert.equal(llamada.url, 'http://api.prueba/api/v1/reportes/existencias?formato=pdf');
      assert.equal(llamada.opciones.method, 'GET');
      assert.equal(llamada.opciones.headers.Authorization, 'Bearer tok-123');
      assert.equal(archivo.nombre, 'existencias-2026-11-30.pdf');
      assert.ok(archivo.blob.size > 0);
    } finally { globalThis.fetch = original; }
  });

  test('si la API no manda nombre usa el último tramo de la ruta', async () => {
    const original = globalThis.fetch;
    globalThis.fetch = async () => respuesta({ headers: { get: () => null } });
    try {
      const http = createHttpClient({ baseUrl: 'http://api.prueba', getToken: async () => 't' });
      assert.equal((await http.descargar('/reportes/stock-bajo?formato=xlsx')).nombre, 'stock-bajo.xlsx');
    } finally { globalThis.fetch = original; }
  });

  test('un error de la API se convierte en ApiError con su estado', async () => {
    const original = globalThis.fetch;
    globalThis.fetch = async () => respuesta({ ok: false, status: 403, json: async () => ({ error: 'PROHIBIDO', mensaje: 'x' }) });
    try {
      const http = createHttpClient({ baseUrl: 'http://api.prueba', getToken: async () => 't' });
      await assert.rejects(http.descargar('/reportes/mas-vendidos?formato=pdf'), (e) => e.status === 403 && /permiso/i.test(e.message));
    } finally { globalThis.fetch = original; }
  });
});
