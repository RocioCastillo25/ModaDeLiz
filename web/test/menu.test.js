import { test } from 'node:test';
import assert from 'node:assert/strict';
import { enlacesPara } from '../src/auth/menu.js';

test('la administradora y el gerente ven el catálogo, existencias, traspasos, reportes y carga', () => {
  for (const rol of ['administrador', 'gerente']) {
    assert.deepEqual(enlacesPara(rol).map((e) => e.to), ['/', '/existencias', '/traspasos', '/reportes', '/carga']);
  }
});

test('un empleado no ve ningún enlace de la web', () => {
  assert.deepEqual(enlacesPara('empleado'), []);
});

test('un rol desconocido no ve ningún enlace', () => {
  assert.deepEqual(enlacesPara(undefined), []);
});