// Controlador mínimo de Firefox por WebDriver BiDi (sin dependencias).
import { spawn } from 'node:child_process';
import { mkdtempSync, writeFileSync, mkdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';

const FF = 'C:/Program Files/Mozilla Firefox/firefox.exe';
const OUT = path.resolve(path.dirname(new URL(import.meta.url).pathname.slice(1)), 'shots');
mkdirSync(OUT, { recursive: true });

export async function launch({ width = 1440, height = 900, headless = !process.env.FF_VISIBLE } = {}) {
  const profile = mkdtempSync(path.join(tmpdir(), 'ffprof-'));
  writeFileSync(path.join(profile, 'user.js'), 'user_pref("intl.locale.requested","es-MX");\nuser_pref("intl.accept_languages","es-MX,es");\n'
    + `user_pref("browser.download.folderList",2);\nuser_pref("browser.download.dir","${path.join(OUT, '..', 'descargas').replace(/\\/g, '\\\\')}");\nuser_pref("browser.download.useDownloadDir",true);\nuser_pref("browser.download.always_ask_before_handling_new_types",false);\n`);
  mkdirSync(path.join(OUT, '..', 'descargas'), { recursive: true });
  const proc = spawn(FF, [...(headless ? ['--headless'] : []), '--no-remote', '--profile', profile, '--remote-debugging-port', '9333'], { stdio: ['ignore', 'pipe', 'pipe'] });
  await new Promise((res, rej) => {
    const t = setTimeout(() => rej(new Error('Firefox no arrancó')), 30000);
    proc.stderr.on('data', (d) => { if (String(d).includes('WebDriver BiDi listening')) { clearTimeout(t); res(); } });
  });
  const ws = new WebSocket('ws://127.0.0.1:9333/session');
  await new Promise((r) => ws.addEventListener('open', r));
  let id = 0; const pending = new Map();
  ws.addEventListener('message', (e) => {
    const m = JSON.parse(e.data);
    if (m.id && pending.has(m.id)) { const p = pending.get(m.id); pending.delete(m.id); m.type === 'error' ? p.rej(new Error(m.error + ': ' + m.message)) : p.res(m.result); }
  });
  const send = (method, params = {}) => new Promise((res, rej) => { const i = ++id; pending.set(i, { res, rej }); ws.send(JSON.stringify({ id: i, method, params })); });
  const sess = await send('session.new', { capabilities: {} });
  const tree = await send('browsingContext.getTree', {});
  const context = tree.contexts[0].context;
  await send('browsingContext.setViewport', { context, viewport: { width, height } });
  const b = {
    version: sess.capabilities.browserVersion,
    send, context,
    async go(url) { await send('browsingContext.navigate', { context, url, wait: 'complete' }); await b.sleep(800); },
    async js(fn, ...args) {
      const r = await send('script.callFunction', { functionDeclaration: fn.toString(), arguments: args.map((a) => ({ type: 'string', value: JSON.stringify(a) })), target: { context }, awaitPromise: true, resultOwnership: 'none' });
      if (r.type === 'exception') throw new Error('JS: ' + r.exceptionDetails.text);
      const v = r.result; return v.type === 'string' ? JSON.parse(v.value || 'null') : v.value;
    },
    async viewport(w, h) { await send('browsingContext.setViewport', { context, viewport: { width: w, height: h } }); await b.sleep(400); },
    async shot(name) { const r = await send('browsingContext.captureScreenshot', { context, origin: 'viewport' }); writeFileSync(path.join(OUT, name + '.png'), Buffer.from(r.data, 'base64')); },
    async paste() { await send('input.performActions', { context, actions: [{ type: 'key', id: 'k', actions: [{ type: 'keyDown', value: '' }, { type: 'keyDown', value: 'v' }, { type: 'keyUp', value: 'v' }, { type: 'keyUp', value: '' }] }] }); },
    sleep: (ms) => new Promise((r) => setTimeout(r, ms)),
    async close() { try { await send('browser.close'); } catch {} ws.close(); proc.kill(); },
  };
  return b;
}
