// Las fotos que usa 02_seed.sql deben existir en api/fotos-iniciales/ y tener una ruta válida.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { nombreDeFotoPropia, tipoImagen } = require('../src/domain/fotos');

const seed = fs.readFileSync(path.join(__dirname, '..', '..', 'infra', 'postgres', 'init', '02_seed.sql'), 'utf8');
const carpeta = path.join(__dirname, '..', 'fotos-iniciales');
const rutas = [...seed.matchAll(/'(\/uploads\/prendas\/[^']+)'/g)].map((m) => m[1]);

test('el seed asigna foto a las 4 prendas de ejemplo', () => {
  assert.equal(rutas.length, 4);
});

test('cada foto del seed existe y es una imagen válida', () => {
  for (const ruta of rutas) {
    const nombre = nombreDeFotoPropia(ruta);
    assert.ok(nombre, `ruta inválida: ${ruta}`);
    const buffer = fs.readFileSync(path.join(carpeta, nombre));
    assert.ok(tipoImagen(buffer), `${nombre} no es JPG, PNG ni WebP`);
  }
});
