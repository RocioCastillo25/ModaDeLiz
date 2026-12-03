// Uso (desde la raiz del repositorio, con docker compose arriba):
//   node docs/evidencia/entrega/integracion-3-dic/humo.js infra/keycloak/realm-checklizz.json
// Prueba de humo contra el sistema local. Solo consultas (GET), no modifica datos.
const fs = require('fs');
const realm = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const API = 'http://localhost:3000';
const KC = 'http://localhost:8080/realms/checklizz/protocol/openid-connect/token';

async function token(username) {
  const u = realm.users.find((x) => x.username === username);
  const r = await fetch(KC, {
    method: 'POST',
    body: new URLSearchParams({ grant_type: 'password', client_id: 'checklizz-app', username, password: u.credentials[0].value }),
  });
  const j = await r.json();
  if (!j.access_token) throw new Error(`${username}: ${j.error_description || j.error}`);
  return j.access_token;
}

async function get(path, t) {
  const r = await fetch(API + path, { headers: t ? { Authorization: `Bearer ${t}` } : {} });
  const tipo = (r.headers.get('content-type') || '').split(';')[0];
  const buf = Buffer.from(await r.arrayBuffer());
  let detalle = `${buf.length} bytes ${tipo}`;
  if (tipo === 'application/json') {
    const j = JSON.parse(buf);
    const lista = Array.isArray(j) ? j : Object.values(j).find(Array.isArray);
    if (r.status >= 400) detalle = j.error || '';
    else if (lista) detalle = `${lista.length} elementos`;
    else detalle = Object.keys(j).join(',');
  } else if (buf.length) detalle += ` inicia="${buf.subarray(0, 4).toString('latin1')}"`;
  return `${r.status} ${path} -> ${detalle}`;
}

(async () => {
  console.log(await get('/health'));
  console.log('sin token:', await get('/api/v1/prendas'));
  const rutas = [
    '/me', '/sucursales', '/usuarios', '/prendas', '/prendas?talla=m', '/prendas?talla=M', '/inventario',
    '/traspasos', '/notificaciones', '/notificaciones/resumen',
    '/reportes/existencias', '/reportes/existencias?formato=pdf', '/reportes/existencias?formato=xlsx',
    '/reportes/stock-bajo', '/reportes/mas-vendidos',
  ];
  for (const nombre of ['admin.lizz', 'gerente.huauchinango', 'empleado.huauchinango']) {
    console.log(`\n== ${nombre}`);
    const t = await token(nombre);
    for (const p of rutas) console.log(await get('/api/v1' + p, t));
  }
  const web = await fetch('http://localhost:5173/');
  console.log('\nweb:', web.status);
})().catch((e) => { console.error('FALLO:', e.message); process.exit(1); });
