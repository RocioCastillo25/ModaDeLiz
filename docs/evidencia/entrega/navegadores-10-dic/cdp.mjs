// Controlador mínimo de Chrome o Edge por el protocolo DevTools (sin dependencias).
// Misma interfaz que ff.mjs: go, js, viewport, shot, paste, sleep, close.
import { spawn } from 'node:child_process';
import { mkdtempSync, writeFileSync, mkdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';

const EXE = {
  chrome: 'C:/Program Files/Google/Chrome/Application/chrome.exe',
  edge: 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
};

export async function launch({ browser = process.env.NAVEGADOR || 'chrome', width = 1440, height = 900, headless = !process.env.VISIBLE } = {}) {
  const base = path.dirname(new URL(import.meta.url).pathname.slice(1));
  const OUT = path.join(base, 'shots-' + browser); mkdirSync(OUT, { recursive: true });
  const DESC = path.join(base, 'descargas'); mkdirSync(DESC, { recursive: true });
  const perfil = mkdtempSync(path.join(tmpdir(), 'cdp-'));
  const port = 9400 + Math.floor(Math.random() * 400);
  const proc = spawn(EXE[browser], [...(headless ? ['--headless=new'] : []), `--remote-debugging-port=${port}`, `--user-data-dir=${perfil}`,
    '--no-first-run', '--no-default-browser-check', '--lang=es-MX', `--window-size=${width},${height}`, 'about:blank'], { stdio: 'ignore' });
  let target;
  for (let i = 0; i < 60 && !target; i++) {
    try { target = (await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find((t) => t.type === 'page'); } catch {}
    if (!target) await new Promise((r) => setTimeout(r, 250));
  }
  const ws = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((r) => ws.addEventListener('open', r));
  let id = 0; const pending = new Map();
  ws.addEventListener('message', (e) => {
    const m = JSON.parse(e.data);
    if (m.id && pending.has(m.id)) { const p = pending.get(m.id); pending.delete(m.id); m.error ? p.rej(new Error(m.error.message)) : p.res(m.result); }
  });
  const send = (method, params = {}) => new Promise((res, rej) => { const i = ++id; pending.set(i, { res, rej }); ws.send(JSON.stringify({ id: i, method, params })); });
  await send('Page.enable'); await send('Runtime.enable');
  await send('Browser.setDownloadBehavior', { behavior: 'allow', downloadPath: DESC }).catch(() => send('Page.setDownloadBehavior', { behavior: 'allow', downloadPath: DESC }));
  const ver = (await send('Browser.getVersion')).product;
  const b = {
    version: ver, send,
    sleep: (ms) => new Promise((r) => setTimeout(r, ms)),
    async go(url) {
      await send('Page.navigate', { url });
      for (let i = 0; i < 60; i++) { await b.sleep(250); try { const r = await send('Runtime.evaluate', { expression: 'document.readyState + "|" + location.href', returnByValue: true }); if (r.result.value.startsWith('complete') && !r.result.value.includes('about:blank')) break; } catch {} }
      await b.sleep(800);
    },
    async js(fn, ...args) {
      const r = await send('Runtime.evaluate', { expression: `(${fn.toString()})(${args.map((a) => JSON.stringify(JSON.stringify(a))).join(',')})`, awaitPromise: true, returnByValue: true, userGesture: true });
      if (r.exceptionDetails) throw new Error('JS: ' + (r.exceptionDetails.exception?.description || r.exceptionDetails.text));
      const v = r.result.value; return typeof v === 'string' ? JSON.parse(v || 'null') : v;
    },
    async viewport(w, h) { await send('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: 1, mobile: false }); await b.sleep(400); },
    async shot(name) { const r = await send('Page.captureScreenshot', { format: 'png' }); writeFileSync(path.join(OUT, name + '.png'), Buffer.from(r.data, 'base64')); },
    // Ctrl+V real: el navegador lee el portapapeles del sistema.
    async paste() {
      for (const type of ['rawKeyDown', 'keyUp']) await send('Input.dispatchKeyEvent', { type, key: 'v', code: 'KeyV', windowsVirtualKeyCode: 86, modifiers: 2, ...(type === 'rawKeyDown' ? { commands: ['paste'] } : {}) });
    },
    async close() { try { await send('Browser.close'); } catch {} ws.close(); proc.kill(); },
  };
  await b.viewport(width, height);
  return b;
}
