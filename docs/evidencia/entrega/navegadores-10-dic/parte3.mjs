import { launch } from './driver.mjs';
import { H } from './helpers.mjs';
const b = await launch(); const h = H(b); const log = (...a) => console.log(...a);
const t1 = async (n = 500) => (await h.text(n)).replace(/\n/g, ' · ');
const menu = async (t) => { const r = await h.click('nav a', t); if (r !== 'ok') log(' menú', t, r); await b.sleep(700); };
const contador = () => h.call('() => document.querySelector("nav .contador")?.textContent ?? "0"');
const botones = () => h.call('() => [...document.querySelectorAll("main button")].filter((e) => e.offsetWidth).map((e) => e.textContent.trim()).join(" | ")');
const accion = async (t) => { log('  ', t, await h.click('main button', t)); await b.sleep(500); const conf = await h.call('() => !!document.querySelector("[role=alertdialog]")'); if (conf) { log('   confirmar:', await h.call('() => [...document.querySelectorAll("[role=alertdialog] button")].map((x) => x.textContent.trim()).join(" | ")')); await h.call('() => document.querySelector("[role=alertdialog] button").click()'); await b.sleep(900); } };
await b.go('http://localhost:5180/'); await h.click('button', 'administradora'); await b.sleep(1200);

log('== N-07 traspasos');
log(' contador inicial', await contador());
await menu('Traspasos'); await h.click('main a', '#1'); await b.sleep(800);
log(' #1:', (await t1(300)).slice(0, 200)); log(' botones:', await botones());
await accion('Aprobar');
log(' tras aprobar:', (await t1(300)).slice(0, 160), '| contador', await contador(), '| botones', await botones());
await accion('en camino');
log(' tras en camino:', (await t1(300)).slice(0, 160), '| contador', await contador(), '| botones', await botones());
await accion('recibido');
log(' tras recibir:', (await t1(300)).slice(0, 160), '| contador', await contador());
await b.shot('n07-recibido');

log('== N-08 campana');
log(' etiqueta:', await h.call('() => document.querySelector(".campana-boton").getAttribute("aria-label")'));
await h.call('() => document.querySelector(".campana-boton").click()'); await b.sleep(600);
log(' panel:', await h.call('() => document.querySelector("[role=dialog][aria-label=Avisos]")?.innerText.replace(/\\n/g, " · ").slice(0, 400)'));
await b.shot('n08-campana');
log(' botones panel:', await h.call('() => [...document.querySelectorAll("[aria-label=Avisos] button, [aria-label=Avisos] a")].map((e) => e.textContent.trim() || e.getAttribute("aria-label")).join(" | ")'));
log(' marcar leído:', await h.click('[aria-label=Avisos] button', 'leíd')); await b.sleep(600);
log(' etiqueta después:', await h.call('() => document.querySelector(".campana-boton").getAttribute("aria-label")'), '| sin leer:', await h.call('() => document.querySelectorAll("[aria-label=Avisos] .punto").length'));
log(' ir al traspaso:', await h.call('() => { const a = document.querySelector("[aria-label=Avisos] a[href*=traspasos]"); if (!a) return "sin enlace"; a.click(); return a.getAttribute("href"); }')); await b.sleep(800);
log(' ->', await h.url());

log('== N-09 reportes (modo demo)');
await menu('Reportes');
log(' pestañas:', await h.call('() => [...document.querySelectorAll("[role=tab]")].map((e) => e.textContent.trim()).join(" | ")'));
for (const tab of await h.call('() => [...document.querySelectorAll("[role=tab]")].map((e) => e.textContent.trim())')) {
  await h.click('[role=tab]', tab); await b.sleep(900);
  log(' ', tab, ':', (await t1(900)).slice(0, 260), '| botones', await botones());
}
await b.shot('n09-reportes');
log(' PDF', await h.click('main button', 'PDF')); await b.sleep(2500);
log(' Excel', await h.click('main button', 'Excel')); await b.sleep(2500);
log(' mensajes:', await h.call('() => [...document.querySelectorAll("main .mensaje, main [role=alert]")].map((m) => m.textContent).join(" | ")'));

log('== N-10 usuarios');
await menu('Usuarios');
log(' lista:', (await t1(600)).slice(0, 300));
await h.click('main a', 'Nuevo'); await b.sleep(800);
log(' guardar vacío', await h.click('form button[type=submit]', '')); await b.sleep(400);
log(' errores:', await h.call('() => [...document.querySelectorAll(".error-campo")].map((e) => e.textContent).join(" | ")'));
log(' campos:', await h.call('() => [...document.querySelectorAll("form label.campo")].map((l) => l.innerText.split("\\n")[0]).join(" | ")'));
log(' llenar:', await h.call(`() => { const out = []; for (const l of document.querySelectorAll('form label.campo')) { const k = l.innerText.split('\\n')[0]; const i = l.querySelector('input,select'); if (!i) continue;
  if (i.tagName === 'SELECT') { i.selectedIndex = 1; i.dispatchEvent(new Event('change', { bubbles: true })); out.push(k + '=' + i.options[1]?.text); continue; }
  const v = /usuario/i.test(k) ? 'prueba.firefox' : /correo/i.test(k) ? 'prueba.firefox@ejemplo.test' : /apellido/i.test(k) ? 'Firefox' : /nombre/i.test(k) ? 'Prueba' : /contrase/i.test(k) ? 'Temporal-2026!' : null; if (v) { setVal(i, v); out.push(k); } }
  const r = document.querySelector('input[name=rol][value]:not(:checked)') || document.querySelector('input[name=rol]'); r.click(); return out.join(',') + ' rol=' + r.value; }`));
log(' guardar', await h.click('form button[type=submit]', '')); await b.sleep(1200);
log(' ->', await h.url(), '|', await h.call('() => [...document.querySelectorAll(".error-campo, main .mensaje")].map((e) => e.textContent).join(" | ")'), '|', (await t1(800)).includes('prueba.firefox') ? 'aparece en la lista' : 'NO aparece');
log(' editar', await h.call('() => { const tr = [...document.querySelectorAll("main tbody tr")].find((t) => t.innerText.includes("prueba.firefox")); const a = tr && [...tr.querySelectorAll("a,button")].find((x) => /editar/i.test(x.textContent + (x.getAttribute("aria-label")||""))); if (!a) return "sin editar: " + (tr?.innerText || ""); a.click(); return "ok"; }')); await b.sleep(800);
log(' en', await h.url(), '| botones', await botones());
await b.shot('n10-editar');
await b.close();
