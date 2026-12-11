import { launch } from './driver.mjs';
import { H } from './helpers.mjs';
const b = await launch(); const h = H(b); const log = (...a) => console.log(...a);
const menu = async (t) => { log(' menú', t, await h.click('nav a', t)); await b.sleep(700); };
const entrar = async (rol) => { await b.go('http://localhost:5180/'); await h.call('() => { localStorage.clear(); sessionStorage.clear(); }'); await b.go('http://localhost:5180/'); log(' entrar', await h.click('button', rol)); await b.sleep(1200); };

log('== N-01 menú por rol');
await entrar('administradora');
log(' admin menú:', await h.call('() => [...document.querySelectorAll("nav a")].map((a) => a.textContent.trim()).join(" | ")'));
await entrar('gerente');
log(' gerente menú:', await h.call('() => [...document.querySelectorAll("nav a")].map((a) => a.textContent.trim()).join(" | ")'));
log(' gerente cabecera:', await h.call('() => document.querySelector("header")?.innerText.replace(/\\n/g, " · ")'));
await b.shot('n01-gerente');

log('== N-02 cifras del inicio');
await entrar('administradora');
const cifras = await h.call('() => [...document.querySelectorAll("main a.cifra, main .cifra")].map((e) => e.innerText.replace(/\\n/g, " ") + " -> " + (e.getAttribute("href") || e.tagName))');
log(' cifras:', cifras);
for (const t of ['esperan tu acción', 'en curso', 'stock bajo', 'Agotadas']) {
  await menu('Inicio');
  log(' clic', t, await h.click('main a', t)); await b.sleep(900);
  log('  ->', await h.url(), '|', (await h.text(400)).replace(/\n/g, ' · ').slice(0, 300));
}

log('== N-03 catálogo');
await menu('Catálogo');
log(' tabla:', (await h.text(500)).replace(/\n/g, ' · ').slice(0, 400));
log(' cuadrícula', await h.click('button', 'Cuadrícula')); await b.sleep(500);
await b.shot('n03-cuadricula');
log(' tarjetas:', await h.call('() => document.querySelectorAll("main .grid > *, main [class*=cuadricula] > *").length'));
log(' controles:', await h.call('() => [...document.querySelectorAll("main input, main select")].map((e) => e.tagName + ":" + (e.getAttribute("aria-label") || e.placeholder || e.name || "")).join(" | ")'));
log(' buscar jeans', await h.fill('main input[type=search], main input[placeholder]', 'jeans')); await b.sleep(700);
log(' resultado:', (await h.text(1500)).replace(/\n/g, ' · ').slice(0, 500));
await b.shot('n03-busqueda');

log('== N-05 existencias');
await menu('Existencias');
log(' texto:', (await h.text(600)).replace(/\n/g, ' · ').slice(0, 500));
log(' botones:', await h.call('() => [...document.querySelectorAll("main button, main a.cifra")].map((e) => e.innerText.replace(/\\n/g," ").trim()).slice(0, 20).join(" | ")'));
await b.close();
