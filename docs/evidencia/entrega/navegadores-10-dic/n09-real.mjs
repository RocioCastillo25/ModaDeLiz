// N-09 con la API real: entra por Keycloak con la cuenta de prueba del realm (sin imprimir la contraseña).
import { launch } from './driver.mjs';
import { H } from './helpers.mjs';
import { readFileSync, readdirSync, statSync } from 'node:fs';
import path from 'node:path';
const realm = JSON.parse(readFileSync(process.argv[2], 'utf8'));
const admin = realm.users.find((u) => (u.realmRoles || []).includes('administradora') || (u.groups || []).some((g) => /admin/i.test(g))) || realm.users[0];
const b = await launch(); const h = H(b); const log = (...a) => console.log(...a);
const DESC = path.resolve(path.dirname(new URL(import.meta.url).pathname.slice(1)), 'descargas');
const antes = new Set(readdirSync(DESC));
await b.go('http://localhost:5173/'); await b.sleep(2500);
log(' url', await b.js(() => JSON.stringify(location.host + location.pathname)));
log(' usuario', admin.username);
await h.call(`(u, p) => { setVal(document.querySelector('#username'), u); setVal(document.querySelector('#password'), p); document.querySelector('#kc-login, [type=submit]').click(); }`, admin.username, admin.credentials[0].value);
await b.sleep(4000);
log(' tras entrar', await h.url(), '|', await h.call('() => document.querySelector("header")?.innerText.replace(/\\n/g, " · ")'));
await h.click('nav a', 'Reportes'); await b.sleep(1500);
for (const tab of ['Existencias por sucursal', 'Prendas más vendidas', 'Stock bajo']) {
  await h.click('[role=tab]', tab); await b.sleep(1500);
  log(' ', tab, ':', (await h.text(500)).replace(/\n/g, ' · ').slice(0, 220));
  for (const f of ['PDF', 'Excel']) { log('   ', f, await h.click('main button', f)); await b.sleep(3000); }
  log('   mensajes:', await h.call('() => [...document.querySelectorAll("main .mensaje, main [role=alert]")].map((m) => m.textContent).join(" | ")'));
}
await b.shot('n09-real');
await b.sleep(2000);
for (const f of readdirSync(DESC).filter((f) => !antes.has(f))) {
  const buf = readFileSync(path.join(DESC, f)); log(' descargado', f, statSync(path.join(DESC, f)).size, 'bytes, firma', JSON.stringify(buf.subarray(0, 4).toString('latin1')));
}
log(' Navegador', b.version);
await b.close();
