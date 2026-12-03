// Uso (desde la raiz del repositorio, con docker compose arriba):
//   node docs/evidencia/entrega/integracion-3-dic/carga.js infra/keycloak/realm-checklizz.json
// Prueba de carga local (RNF-03) y permisos de escritura. 30 usuarios simultaneos, solo lecturas.
const fs = require('fs');
const realm = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const API = 'http://localhost:3000/api/v1';
const KC = 'http://localhost:8080/realms/checklizz/protocol/openid-connect/token';
const USUARIOS = 30;
const VUELTAS = 20;

async function token(username) {
  const u = realm.users.find((x) => x.username === username);
  const r = await fetch(KC, {
    method: 'POST',
    body: new URLSearchParams({ grant_type: 'password', client_id: 'checklizz-app', username, password: u.credentials[0].value }),
  });
  return (await r.json()).access_token;
}

(async () => {
  const nombres = ['admin.lizz', 'gerente.huauchinango', 'empleado.huauchinango'];
  const tokens = await Promise.all(nombres.map(token));

  // Permisos de escritura: cuerpo vacio, asi no se puede modificar nada.
  const casos = [
    [2, 'POST', '/prendas'], [2, 'PUT', '/inventario'], [2, 'POST', '/usuarios'],
    [1, 'POST', '/usuarios'],
  ];
  for (const [i, metodo, ruta] of casos) {
    const r = await fetch(API + ruta, { method: metodo, headers: { Authorization: `Bearer ${tokens[i]}`, 'Content-Type': 'application/json' }, body: '{}' });
    console.log(`permiso: ${nombres[i]} ${metodo} ${ruta} -> ${r.status}`);
  }

  const rutas = ['/prendas', '/prendas?talla=m', '/inventario', '/traspasos', '/sucursales', '/notificaciones/resumen'];
  const tiempos = [];
  const errores = {};
  const inicio = performance.now();
  await Promise.all(Array.from({ length: USUARIOS }, async (_, u) => {
    for (let v = 0; v < VUELTAS; v++) {
      const ruta = rutas[(u + v) % rutas.length];
      const t0 = performance.now();
      try {
        const r = await fetch(API + ruta, { headers: { Authorization: `Bearer ${tokens[u % 3]}` }, signal: AbortSignal.timeout(30000) });
        await r.arrayBuffer();
        if (r.status !== 200) errores[r.status] = (errores[r.status] || 0) + 1;
      } catch (e) {
        errores[e.name] = (errores[e.name] || 0) + 1;
      }
      tiempos.push(performance.now() - t0);
    }
  }));
  const total = (performance.now() - inicio) / 1000;
  tiempos.sort((a, b) => a - b);
  const p = (q) => Math.round(tiempos[Math.min(tiempos.length - 1, Math.floor(q * tiempos.length))]);
  console.log(`usuarios=${USUARIOS} peticiones=${tiempos.length} duracion=${total.toFixed(1)}s por_segundo=${Math.round(tiempos.length / total)}`);
  console.log(`ms p50=${p(0.5)} p95=${p(0.95)} p99=${p(0.99)} max=${p(1)}`);
  console.log('errores:', JSON.stringify(errores));
})().catch((e) => { console.error('FALLO:', e.message); process.exit(1); });
