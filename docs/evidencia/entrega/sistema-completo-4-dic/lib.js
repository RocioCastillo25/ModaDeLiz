// Ayudas para las pruebas del sistema completo. Lee las contraseñas de prueba del realm sin imprimirlas.
// Las cuentas creadas durante la prueba (gerente.zacatlan) se leen de un JSON local fuera del repositorio,
// indicado en la variable CREDENCIALES_EXTRA: { "usuario": "contraseña" }.
const fs = require('fs');
const path = require('path');
const REALM = path.resolve(__dirname, '../../../../infra/keycloak/realm-checklizz.json');
const EXTRA = process.env.CREDENCIALES_EXTRA || '';
const API = 'http://localhost:3000/api/v1';
const KC = 'http://localhost:8080/realms/checklizz/protocol/openid-connect/token';

function password(username) {
  if (EXTRA && fs.existsSync(EXTRA)) {
    const extra = JSON.parse(fs.readFileSync(EXTRA, 'utf8'));
    if (extra[username]) return extra[username];
  }
  const realm = JSON.parse(fs.readFileSync(REALM, 'utf8'));
  const u = realm.users.find((x) => x.username === username);
  if (!u) throw new Error(`Usuario ${username} no está en el realm`);
  return u.credentials[0].value;
}

async function token(username) {
  const r = await fetch(KC, {
    method: 'POST',
    body: new URLSearchParams({ grant_type: 'password', client_id: 'checklizz-app', username, password: password(username) }),
  });
  const j = await r.json();
  if (!j.access_token) throw new Error(`${username}: ${j.error_description || j.error}`);
  return j.access_token;
}

async function api(t, metodo, ruta, cuerpo) {
  const r = await fetch(API + ruta, {
    method: metodo,
    headers: { Authorization: `Bearer ${t}`, ...(cuerpo ? { 'Content-Type': 'application/json' } : {}) },
    body: cuerpo ? JSON.stringify(cuerpo) : undefined,
  });
  const tipo = r.headers.get('content-type') || '';
  const datos = tipo.includes('json') ? await r.json() : Buffer.from(await r.arrayBuffer());
  return { status: r.status, datos, tipo };
}

module.exports = { token, api, password, EXTRA };
