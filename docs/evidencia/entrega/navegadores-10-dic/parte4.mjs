import { launch } from './driver.mjs';
import { H } from './helpers.mjs';
const b = await launch(); const h = H(b); const log = (...a) => console.log(...a);
const menu = async (t) => { await h.click('nav a', t); await b.sleep(800); };
const contador = () => h.call('() => document.querySelector("nav .contador")?.textContent ?? "0"');
const estado = () => h.call('() => document.querySelector("main h1")?.parentElement.innerText.replace(/\\n/g, " ").slice(0, 60)');
const esperarBoton = async (t) => { for (let i = 0; i < 20; i++) { const ok = await h.call('(t) => [...document.querySelectorAll("main button")].some((e) => e.offsetWidth && e.textContent.includes(t))', t); if (ok) return i * 250; await b.sleep(250); } return 'NUNCA'; };
const accion = async (t) => { log('  espera botón', t, await esperarBoton(t), 'ms'); log('  clic', await h.click('main button', t)); await b.sleep(400);
  const conf = await h.call('() => [...document.querySelectorAll("[role=alertdialog] button")].map((x) => x.textContent.trim())'); if (conf.length) { log('   confirmar', conf.join(' | ')); await h.call('() => document.querySelector("[role=alertdialog] button").click()'); }
  const t0 = Date.now(); await b.sleep(300); log('   estado', await estado(), '| contador', await contador()); await b.sleep(1500); log('   +1.5 s estado', await estado(), '| contador', await contador(), `(${Date.now() - t0} ms)`); };
await b.go('http://localhost:5180/'); await h.click('button', 'administradora'); await b.sleep(1200);

log('== N-07');
log(' contador', await contador());
await menu('Traspasos'); await h.click('main a', '#1'); await b.sleep(900);
await accion('Aprobar'); await accion('en camino'); await accion('recibido');
await menu('Inicio'); log(' inicio: contador', await contador(), '|', await h.call('() => [...document.querySelectorAll("main .cifra")].slice(0,2).map((e) => e.innerText.replace(/\\n/g, " ")).join(" | ")'));

log('== N-08 clic en un aviso');
await h.call('() => document.querySelector(".campana-boton").click()'); await b.sleep(600);
log(' aviso:', await h.call('() => { const x = document.querySelector("[aria-label=Avisos] li button, [aria-label=Avisos] .aviso, [aria-label=Avisos] li"); if (!x) return "sin avisos"; const t = x.innerText.replace(/\\n/g, " "); (x.querySelector("button,a") || x).click(); return t; }')); await b.sleep(900);
log(' ->', await h.url(), '| panel abierto:', await h.call('() => !!document.querySelector("[aria-label=Avisos]")'));

log('== N-10 desactivar');
await menu('Usuarios');
log(' desactivar Ana', await h.call('() => { const tr = [...document.querySelectorAll("main tbody tr")].find((t) => t.innerText.includes("Ana López")); const x = [...tr.querySelectorAll("button")].find((y) => y.textContent.includes("Desactivar")); x.click(); return "ok"; }')); await b.sleep(500);
log(' confirmación:', await h.call('() => [...document.querySelectorAll("[role=alertdialog] button, main .confirmacion button")].map((x) => x.textContent.trim()).join(" | ")'));
await h.call('() => { const x = [...document.querySelectorAll("[role=alertdialog] button, main .confirmacion button")].find((y) => /desactivar/i.test(y.textContent)); x && x.click(); }'); await b.sleep(1000);
log(' fila Ana:', await h.call('() => [...document.querySelectorAll("main tbody tr")].find((t) => t.innerText.includes("Ana López"))?.innerText.replace(/\\s+/g, " ")'));

log('== N-11 anchos');
for (const w of [1280, 1024]) {
  await b.viewport(w, 800);
  for (const p of ['Inicio', 'Catálogo', 'Existencias', 'Cargar o ajustar', 'Traspasos', 'Reportes', 'Usuarios']) {
    await menu(p); const o = await h.overflow(); log(` ${w} ${p}:`, o.length ? o.join(' ; ') : 'sin desbordes');
    await b.shot(`n11-${w}-${p.split(' ')[0].normalize('NFD').replace(/[^\w]/g, '')}`);
  }
}
await b.close();
