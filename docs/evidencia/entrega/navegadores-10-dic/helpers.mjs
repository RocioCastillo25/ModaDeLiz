// Funciones que se inyectan en la página (cada una recibe argumentos como JSON y devuelve JSON).
export function H(b) {
  const call = (body, ...args) => b.js(`async (...a) => { const args = a.map((x) => JSON.parse(x));
    const vis = (e) => !!(e.offsetWidth || e.offsetHeight || e.getClientRects().length);
    const byText = (sel, t) => [...document.querySelectorAll(sel)].filter(vis).find((e) => e.textContent.replace(/\\s+/g,' ').trim().includes(t));
    const setVal = (el, v) => { const p = el.tagName === 'TEXTAREA' ? HTMLTextAreaElement.prototype : el.tagName === 'SELECT' ? HTMLSelectElement.prototype : HTMLInputElement.prototype;
      Object.getOwnPropertyDescriptor(p, 'value').set.call(el, v); el.dispatchEvent(new Event('input', { bubbles: true })); el.dispatchEvent(new Event('change', { bubbles: true })); };
    const r = await (${body})(...args); return JSON.stringify(r === undefined ? null : r); }`, ...args);
  return {
    call,
    text: (n = 3000) => call('(n) => document.querySelector("main")?.innerText.slice(0, n) ?? document.body.innerText.slice(0, n)', n),
    url: () => call('() => location.pathname + location.search'),
    click: (sel, t) => call('(sel, t) => { const e = byText(sel, t); if (!e) return "NO ENCONTRADO: " + t; e.click(); return "ok"; }', sel, t),
    fill: (sel, v) => call('(sel, v) => { const e = document.querySelector(sel); if (!e) return "NO: " + sel; setVal(e, v); return "ok"; }', sel, v),
    overflow: () => call(`() => {
      const out = []; const W = document.documentElement.clientWidth;
      if (document.documentElement.scrollWidth > W + 1) out.push('página con scroll horizontal: ' + document.documentElement.scrollWidth + ' > ' + W);
      for (const e of document.querySelectorAll('main *')) { const r = e.getBoundingClientRect(); if (r.width && r.right > W + 1 && getComputedStyle(e).position !== 'fixed') { let p = e.parentElement, clipped = false; while (p) { const s = getComputedStyle(p); if (/auto|scroll|hidden/.test(s.overflowX) && p.getBoundingClientRect().right <= W + 1) { clipped = true; break; } p = p.parentElement; } if (!clipped) out.push((e.tagName + '.' + (e.className||'')).slice(0,60) + ' right=' + Math.round(r.right)); } }
      return out.slice(0, 8); }`),
  };
}
