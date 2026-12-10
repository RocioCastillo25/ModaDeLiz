import { launch } from './driver.mjs';
import { H } from './helpers.mjs';
const b = await launch(); const h = H(b); const log = (...a) => console.log(...a);
const t1 = async (n = 500) => (await h.text(n)).replace(/\n/g, ' · ');
const menu = async (t) => { const r = await h.click('nav a', t); if (r !== 'ok') log(' menú', t, r); await b.sleep(700); };
const entrar = async (rol) => { await b.go('http://localhost:5180/'); await h.call('() => { localStorage.clear(); sessionStorage.clear(); }'); await b.go('http://localhost:5180/'); await h.click('button', rol); await b.sleep(1200); };
const selects = () => h.call('() => [...document.querySelectorAll("main select")].map((s) => s.options[s.selectedIndex]?.text).join(" | ")');

await entrar('administradora');
log('== N-02 filtro puesto');
await menu('Inicio'); await h.click('main a', 'en curso'); await b.sleep(800); log(' en curso selects:', await selects());
await menu('Inicio'); await h.click('main a', 'stock bajo'); await b.sleep(800); log(' stock bajo selects:', await selects(), '| filas:', await h.call('() => document.querySelectorAll("main tbody tr").length'));

log('== N-03 filtros catálogo');
await menu('Catálogo');
log(' categoría Vestidos', await h.fill('main input[placeholder^="Blusas"]', 'Vestidos')); await b.sleep(700);
log(' ->', (await t1(800)).slice(-200));
log(' limpiar', await h.click('main button', 'Limpiar')); await b.sleep(500);

log('== N-05 existencias: filtro y volver de la ficha');
await menu('Existencias');
log(' clic Agotadas', await h.click('main .cifra, main button', 'Agotadas')); await b.sleep(700);
log(' url', await h.url(), 'selects', await selects(), 'filas', await h.call('() => document.querySelectorAll("main tbody tr").length'));
log(' abrir prenda', await h.call('() => { const a = document.querySelector("main tbody a:not(.enlace-historial)"); if (!a) return "sin enlace"; a.click(); return a.textContent; }')); await b.sleep(900);
log(' ficha', await h.url());
log(' volver', await h.click('main a', 'Volver')); await b.sleep(900);
log(' tras volver url', await h.url(), 'selects', await selects(), 'filas', await h.call('() => document.querySelectorAll("main tbody tr").length'));
log(' clic Con stock bajo', await h.click('main .cifra, main button', 'stock bajo')); await b.sleep(600);
log(' url', await h.url(), 'filas', await h.call('() => document.querySelectorAll("main tbody tr").length'));

log('== N-04 alta de prenda con foto');
await menu('Catálogo'); await h.click('main a', 'Nueva prenda'); await b.sleep(800);
log(' campos:', await h.call('() => [...document.querySelectorAll("form label.campo")].map((l) => l.innerText.split("\\n")[0]).join(" | ")'));
log(' guardar vacío', await h.click('form button[type=submit]', '')); await b.sleep(400);
log(' errores:', await h.call('() => [...document.querySelectorAll(".error-campo")].map((e) => e.textContent).join(" | ")'));
const foto = await h.call(`async () => {
  const c = Object.assign(document.createElement('canvas'), { width: 60, height: 80 }); const g = c.getContext('2d'); g.fillStyle = '#d63384'; g.fillRect(0, 0, 60, 80);
  const blob = await new Promise((r) => c.toBlob(r, 'image/png'));
  const dt = new DataTransfer(); dt.items.add(new File([blob], 'prueba-firefox.png', { type: 'image/png' }));
  const inp = document.querySelector('form input[type=file]'); inp.files = dt.files; inp.dispatchEvent(new Event('change', { bubbles: true }));
  await new Promise((r) => setTimeout(r, 600));
  const img = document.querySelector('img.vista-previa'); return img ? 'vista previa ' + img.naturalWidth + 'x' + img.naturalHeight + ' · ' + document.querySelector('.subir-foto .ayuda').textContent : 'SIN VISTA PREVIA';
}`);
log(' foto:', foto);
log(' llenar:', await h.call(`() => { const ls = [...document.querySelectorAll('form label.campo')];
  const v = { 'Código': '7501000000999', 'Descripción': 'Blusa prueba Firefox', 'Marca': 'Lizz', 'Categoría': 'Blusas', 'Temporada': 'Todo el año', 'Precio': '199' };
  const out = []; for (const l of ls) { const k = Object.keys(v).find((k) => l.innerText.startsWith(k)); const i = l.querySelector('input,select,textarea'); if (k && i) { if (i.tagName === 'SELECT') { i.selectedIndex = 1; i.dispatchEvent(new Event('change', { bubbles: true })); out.push(k + '=sel'); } else { setVal(i, v[k]); out.push(k); } } } return out.join(','); }`));
await b.shot('n04-form');
log(' guardar', await h.click('form button[type=submit]', '')); await b.sleep(1500);
log(' ->', await h.url(), (await t1(400)).slice(0, 300));
await b.shot('n04-guardada');

log('== N-06 cargar inventario');
await menu('Cargar o ajustar');
log(' pegar 2 filas', await h.call(`() => { const inp = document.querySelector('input[aria-label="Código, fila 1"]'); inp.focus();
  const dt = new DataTransfer(); dt.setData('text/plain', '7501000000011\\tHuauchinango\\tM\\tBlanco\\t2\\n7501000000028\\tHuauchinango\\t30\\tNegro\\t3');
  inp.dispatchEvent(new ClipboardEvent('paste', { clipboardData: dt, bubbles: true, cancelable: true })); return 'ok'; }`)); await b.sleep(600);
log(' filas:', await h.call('() => [...document.querySelectorAll("main tbody tr")].map((tr) => [...tr.querySelectorAll("input,select")].map((i) => i.tagName === "SELECT" ? i.options[i.selectedIndex]?.text : i.value).join("/")).join(" ; ")'));
await b.shot('n06-pegado');
log(' sumar', await h.click('main button', 'Sumar al inventario')); await b.sleep(1500);
log(' ->', (await t1(1500)).match(/(guard|sum|error|falt|fila)[^·]{0,120}/gi)?.slice(0, 4));
log(' plantilla', await h.click('main button', 'Plantilla')); await b.sleep(1500);
const csv = await h.call(`async () => {
  const txt = 'codigo,sucursal,talla,color,cantidad\\n7501000000035,Zacatlan,CH,Rosa,1\\n';
  const dt = new DataTransfer(); dt.items.add(new File([txt], 'carga.csv', { type: 'text/csv' }));
  const inp = document.querySelector('main input[type=file]'); inp.files = dt.files; inp.dispatchEvent(new Event('change', { bubbles: true }));
  await new Promise((r) => setTimeout(r, 800));
  return [...document.querySelectorAll("main tbody tr")].map((tr) => [...tr.querySelectorAll("input,select")].map((i) => i.tagName === "SELECT" ? i.options[i.selectedIndex]?.text : i.value).join("/")).join(" ; ") + ' || ' + ([...document.querySelectorAll('main .mensaje')].map((m) => m.textContent).join(' | ')); }`);
log(' csv:', csv);
await b.close();
