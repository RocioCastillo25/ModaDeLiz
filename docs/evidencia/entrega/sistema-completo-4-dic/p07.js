// P-07 (lado de la app): lo que consulta la app como empleado para la prenda nueva.
const { token, api } = require('./lib');
(async () => {
  const t = await token('empleado.huauchinango');
  const r = await api(t, 'GET', '/prendas/codigo/7501000000059');
  console.log('escaneo por código ->', r.status);
  const p = r.datos;
  console.log('ficha:', JSON.stringify({ id: p.id, descripcion: p.descripcion, foto: p.foto_url ?? p.fotoUrl ?? p.foto }));
  const ex = p.existencias || p.inventario || [];
  for (const e of ex) console.log('  ', JSON.stringify(e));
  const foto = p.foto_url ?? p.fotoUrl ?? p.foto;
  if (foto) {
    const url = foto.startsWith('http') ? foto : `http://localhost:3000${foto.startsWith('/') ? '' : '/'}${foto}`;
    const f = await fetch(url);
    console.log('foto', url, '->', f.status, f.headers.get('content-type'), (await f.arrayBuffer()).byteLength, 'bytes');
  }
  if (!ex.length) console.log('claves de la ficha:', Object.keys(p).join(', '));
})().catch((e) => { console.error('FALLO', e.message); process.exit(1); });
