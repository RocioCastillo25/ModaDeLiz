import { test } from 'node:test';
import assert from 'node:assert/strict';
import { enlacesPara, gruposPara } from '../src/auth/menu.js';

test('la administradora ve inventario, traspasos, reportes y usuarios', () => {
  assert.deepEqual(enlacesPara('administrador').map((e) => e.to), ['/', '/existencias', '/carga', '/traspasos', '/reportes', '/usuarios']);
});

test('el gerente ve inventario, traspasos y reportes, pero no usuarios', () => {
  assert.deepEqual(enlacesPara('gerente').map((e) => e.to), ['/', '/existencias', '/carga', '/traspasos', '/reportes']);
});

test('el menú se agrupa por secciones en orden', () => {
  const grupos = gruposPara('gerente');
  assert.deepEqual(grupos.map((g) => g.grupo), ['Inventario', 'Operación']);
  assert.deepEqual(grupos[1].enlaces.map((e) => e.to), ['/traspasos', '/reportes']);
});

test('un empleado no ve ningún enlace de la web', () => {
  assert.deepEqual(enlacesPara('empleado'), []);
  assert.deepEqual(gruposPara('empleado'), []);
});

test('un rol desconocido no ve ningún enlace', () => {
  assert.deepEqual(enlacesPara(undefined), []);
});
