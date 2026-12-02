import { test } from 'node:test';
import assert from 'node:assert/strict';
import { enlacesPara } from '../src/auth/menu.js';

test('la administradora ve inventario y usuarios', () => {
  assert.deepEqual(enlacesPara('administrador').map((e) => e.to), ['/', '/existencias', '/carga', '/usuarios']);
});

test('el gerente ve inventario pero no usuarios', () => {
  assert.deepEqual(enlacesPara('gerente').map((e) => e.to), ['/', '/existencias', '/carga']);
});

test('un empleado no ve ningún enlace de la web', () => {
  assert.deepEqual(enlacesPara('empleado'), []);
});

test('un rol desconocido no ve ningún enlace', () => {
  assert.deepEqual(enlacesPara(undefined), []);
});