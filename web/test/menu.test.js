import { test } from 'node:test';
import assert from 'node:assert/strict';
import { enlacesPara } from '../src/auth/menu.js';

test('la administradora ve inventario, traspasos y usuarios', () => {
  assert.deepEqual(enlacesPara('administrador').map((e) => e.to), ['/', '/existencias', '/traspasos', '/carga', '/usuarios']);
});

test('el gerente ve inventario y traspasos, pero no usuarios', () => {
  assert.deepEqual(enlacesPara('gerente').map((e) => e.to), ['/', '/existencias', '/traspasos', '/carga']);
});

test('un empleado no ve ningún enlace de la web', () => {
  assert.deepEqual(enlacesPara('empleado'), []);
});

test('un rol desconocido no ve ningún enlace', () => {
  assert.deepEqual(enlacesPara(undefined), []);
});