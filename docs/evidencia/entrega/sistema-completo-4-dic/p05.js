// P-05: descarga los tres reportes en PDF y Excel como administradora y como gerente.
const fs = require('fs');
const path = require('path');
const { token, api } = require('./lib');
const DIR = path.join(require('os').tmpdir(), 'checklizz-reportes');
fs.mkdirSync(DIR, { recursive: true });
(async () => {
  for (const quien of ['admin.lizz', 'gerente.huauchinango']) {
    const t = await token(quien);
    for (const rep of ['existencias', 'stock-bajo', 'mas-vendidos']) {
      const json = await api(t, 'GET', `/reportes/${rep}`);
      const lista = Array.isArray(json.datos) ? json.datos : Object.values(json.datos || {}).find(Array.isArray);
      const resumen = json.status === 200 ? `${lista ? lista.length : '?'} renglones` : json.datos.error;
      const archivos = [];
      for (const f of ['pdf', 'xlsx']) {
        const r = await api(t, 'GET', `/reportes/${rep}?formato=${f}`);
        if (r.status !== 200) { archivos.push(`${f}: ${r.status}`); continue; }
        const nombre = path.join(DIR, `${quien}-${rep}.${f}`);
        fs.writeFileSync(nombre, r.datos);
        archivos.push(`${f}: ${r.status} ${r.datos.length} bytes`);
      }
      console.log(`${quien} ${rep}: json ${json.status} (${resumen}) · ${archivos.join(' · ')}`);
    }
  }
})().catch((e) => { console.error('FALLO', e.message); process.exit(1); });
