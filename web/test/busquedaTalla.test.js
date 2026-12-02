// Búsqueda por talla (RF-03) en los datos simulados: se comporta igual que la API (no distingue mayúsculas).
import { test } from 'node:test';
import assert from 'node:assert/strict';

import { createMockRepository } from '../src/repositories/mockRepository.js';

test('la búsqueda por talla ignora mayúsculas, igual que la API', async () => {
  const repo = createMockRepository({ id: 1, rol: 'administrador', sucursalId: 1 });
  const codigos = async (talla) => (await repo.buscarPrendas({ talla })).map((p) => p.codigo_barras);
  const conM = await codigos('M');
  assert.ok(conM.length > 0);
  assert.deepEqual(await codigos('m'), conM);
  assert.deepEqual(await codigos('ch'), await codigos('CH'));
});
