// Sube las ilustraciones de ejemplo a las prendas del sistema real (POST /prendas/{id}/foto).
// Sirve después de levantar el sistema desde cero, que deja las prendas de ejemplo sin foto.
//
// Uso, desde la raíz del repositorio y con `docker compose up -d`:
//   node docs/ilustraciones-prendas/subir-fotos.js
//
// Busca cada prenda por su código de barras, así no depende de los id. Entra como admin.lizz con la
// contraseña de prueba de infra/keycloak/realm-checklizz.json (no la imprime).
const fs = require('fs');
const path = require('path');

const RAIZ = path.resolve(__dirname, '../..');
const FOTOS = path.join(RAIZ, 'web/public/fotos-demo');
const API = 'http://localhost:3000/api/v1';
const KC = 'http://localhost:8080/realms/checklizz/protocol/openid-connect/token';

const POR_CODIGO = {
  '7501000000011': '1-blusa.png',
  '7501000000028': '2-jeans.png',
  '7501000000035': '3-vestido.png',
  '7501000000042': '4-sueter.png',
  '7501000000059': '5-falda.png', // solo existe si se dio de alta en las pruebas (P-07)
};

async function tokenAdmin() {
  const realm = JSON.parse(fs.readFileSync(path.join(RAIZ, 'infra/keycloak/realm-checklizz.json'), 'utf8'));
  const u = realm.users.find((x) => x.username === 'admin.lizz');
  const r = await fetch(KC, {
    method: 'POST',
    body: new URLSearchParams({ grant_type: 'password', client_id: 'checklizz-app', username: u.username, password: u.credentials[0].value }),
  });
  const j = await r.json();
  if (!j.access_token) throw new Error(`Keycloak: ${j.error_description || j.error}`);
  return j.access_token;
}

(async () => {
  const t = await tokenAdmin();
  for (const [codigo, archivo] of Object.entries(POR_CODIGO)) {
    const ficha = await fetch(`${API}/prendas/codigo/${codigo}`, { headers: { Authorization: `Bearer ${t}` } });
    if (ficha.status === 404) { console.log(`${codigo}: no existe, se omite`); continue; }
    const { id, descripcion } = await ficha.json();
    const form = new FormData();
    form.append('foto', new Blob([fs.readFileSync(path.join(FOTOS, archivo))], { type: 'image/png' }), archivo);
    const r = await fetch(`${API}/prendas/${id}/foto`, { method: 'POST', headers: { Authorization: `Bearer ${t}` }, body: form });
    const j = await r.json();
    console.log(`${codigo} ${descripcion} -> ${r.status} ${j.foto_url ?? j.error}`);
  }
})().catch((e) => { console.error('FALLO:', e.message); process.exit(1); });
