// Abre los Excel con exceljs (el mismo paquete de la API) y revisa la estructura de los PDF.
const fs = require('fs');
const path = require('path');
const ExcelJS = require(path.resolve(__dirname, '../../../../api/node_modules/exceljs'));
const DIR = path.join(require('os').tmpdir(), 'checklizz-reportes');
(async () => {
  for (const f of fs.readdirSync(DIR).sort()) {
    const ruta = path.join(DIR, f);
    if (f.endsWith('.xlsx')) {
      const libro = new ExcelJS.Workbook();
      await libro.xlsx.readFile(ruta);
      const hoja = libro.worksheets[0];
      const filas = [];
      hoja.eachRow((r) => filas.push(r.values.slice(1).map((v) => (v && v.richText ? v.richText.map((x) => x.text).join('') : v)).join(' | ')));
      console.log(`\n${f}: hoja "${hoja.name}", ${hoja.rowCount} filas`);
      for (const l of filas.slice(0, 8)) console.log('   ', l);
    } else {
      const b = fs.readFileSync(ruta).toString('latin1');
      const paginas = (b.match(/\/Type\s*\/Page[^s]/g) || []).length;
      console.log(`\n${f}: inicia ${b.slice(0, 8)}, termina con %%EOF: ${b.trimEnd().endsWith('%%EOF')}, páginas: ${paginas}`);
    }
  }
})().catch((e) => { console.error('FALLO', e.message); process.exit(1); });
