// Pruebas de los avisos de la campana (RF-07 en la web) sobre el repositorio simulado,
// que replica las reglas de la API: cada persona solo ve y marca sus propios avisos.
import { test, describe } from 'node:test';
import assert from 'node:assert/strict';

import { createMockRepository } from '../src/repositories/mockRepository.js';
import { cuando, enlaceAviso, textoContador, textoTipo, tonoTipo } from '../src/pages/notificaciones.js';

const admin = { id: 1, nombre: 'Dueña', rol: 'administrador', sucursalId: null };
const gerente = { id: 2, nombre: 'Gerente', rol: 'gerente', sucursalId: 1 };
const sinAvisos = { id: 99, nombre: 'Nueva', rol: 'gerente', sucursalId: 3 };

describe('Avisos · cómo se muestran', () => {
  test('cada tipo tiene etiqueta y tono; uno desconocido no rompe la lista', () => {
    assert.equal(textoTipo('TRASPASO_SOLICITADO'), 'Nueva solicitud');
    assert.equal(tonoTipo('TRASPASO_RECHAZADO'), 'agotado');
    assert.equal(textoTipo('OTRO'), 'Aviso');
    assert.equal(tonoTipo('OTRO'), 'info');
  });

  test('el aviso lleva a su traspaso; sin traspaso no lleva a ningún lado', () => {
    assert.equal(enlaceAviso({ id_traspaso: 7 }), '/traspasos/7');
    assert.equal(enlaceAviso({ id_traspaso: null }), null);
  });

  test('la hora se muestra relativa y, pasada una semana, como fecha', () => {
    const ahora = Date.parse('2026-12-02T12:00:00Z');
    assert.equal(cuando('2026-12-02T11:59:45Z', ahora), 'ahora');
    assert.match(cuando('2026-12-02T11:55:00Z', ahora), /5 minutos/);
    assert.match(cuando('2026-12-02T09:00:00Z', ahora), /3 horas/);
    assert.equal(cuando('2026-12-01T12:00:00Z', ahora), 'ayer');
    assert.match(cuando('2026-11-20T12:00:00Z', ahora), /2026/);
  });

  test('el contador se corta en 99+', () => {
    assert.equal(textoContador(7), '7');
    assert.equal(textoContador(150), '99+');
  });
});

describe('Avisos · repositorio simulado', () => {
  test('cada persona ve solo sus avisos, del más reciente al más antiguo', async () => {
    const avisos = await createMockRepository(gerente).listNotificaciones();
    assert.ok(avisos.length > 0);
    assert.ok(avisos.every((n) => !('id_usuario' in n)));
    const fechas = avisos.map((n) => n.creada_en);
    assert.deepEqual(fechas, [...fechas].sort().reverse());
    assert.deepEqual(await createMockRepository(sinAvisos).listNotificaciones(), []);
  });

  test('el filtro "solo sin leer" y el límite funcionan', async () => {
    const repo = createMockRepository(gerente);
    assert.ok((await repo.listNotificaciones({ soloNoLeidas: true })).every((n) => !n.leida));
    assert.equal((await repo.listNotificaciones({ limite: 1 })).length, 1);
  });

  test('marcar uno baja el contador; un aviso ajeno responde 404', async () => {
    const repo = createMockRepository(gerente);
    const antes = (await repo.resumenNotificaciones()).no_leidas;
    const [primero] = await repo.listNotificaciones({ soloNoLeidas: true });
    assert.equal((await repo.marcarNotificacionLeida(primero.id)).leida, true);
    assert.equal((await repo.resumenNotificaciones()).no_leidas, antes - 1);

    const [deAdmin] = await createMockRepository(admin).listNotificaciones();
    await assert.rejects(repo.marcarNotificacionLeida(deAdmin.id), { status: 404 });
  });

  test('marcar todas deja el contador en cero y solo toca los avisos propios', async () => {
    const repoAdmin = createMockRepository(admin);
    const delAdmin = (await repoAdmin.resumenNotificaciones()).no_leidas;
    const repo = createMockRepository(gerente);
    await repo.marcarNotificacionesLeidas();
    assert.equal((await repo.resumenNotificaciones()).no_leidas, 0);
    assert.equal((await repoAdmin.resumenNotificaciones()).no_leidas, delAdmin);
  });
});
