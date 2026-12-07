// Reglas de las pantallas de reportes (WEB-05 / RF-13, RF-14, RF-15), sin interfaz.
// Replican las de la API (api/src/services/reportesService.js) solo para mostrar lo que corresponde al rol;
// la API sigue siendo quien decide (responde 403 o 400 si algo no procede).

export const REPORTES = [
  { clave: 'existencias', texto: 'Existencias por sucursal', roles: ['administrador', 'gerente'] },
  // Lo más vendido es información comercial de toda la cadena: solo la administradora
  { clave: 'mas-vendidos', texto: 'Prendas más vendidas', roles: ['administrador'] },
  { clave: 'stock-bajo', texto: 'Stock bajo', roles: ['administrador', 'gerente'] },
];

export const FORMATOS_DESCARGA = [
  { formato: 'pdf', texto: 'Descargar PDF' },
  { formato: 'xlsx', texto: 'Descargar Excel' },
];

export const reportesPara = (rol) => REPORTES.filter((r) => r.roles.includes(rol));

/** `AAAA-MM-DD` que además es un día real del calendario (rechaza 2026-02-30). */
export function esFechaIso(texto) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(texto)) return false;
  const fecha = new Date(`${texto}T00:00:00Z`);
  return !Number.isNaN(fecha.getTime()) && fecha.toISOString().slice(0, 10) === texto;
}

/** Mensaje de error del periodo, o null si es válido. Las fechas ISO se comparan bien como texto. */
export function validarPeriodo({ desde, hasta } = {}) {
  if ((desde && !esFechaIso(desde)) || (hasta && !esFechaIso(hasta))) return 'Escribe una fecha real, con el formato AAAA-MM-DD.';
  if (desde && hasta && desde > hasta) return 'La fecha "desde" no puede ser posterior a "hasta".';
  return null;
}

export function periodoTexto({ desde, hasta } = {}) {
  if (desde && hasta) return `Del ${desde} al ${hasta}`;
  if (desde) return `Desde el ${desde}`;
  if (hasta) return `Hasta el ${hasta}`;
  return 'Todo el historial';
}

/** Cifras del aviso de stock bajo: cuántas están agotadas (0 piezas) y cuántas solo bajas. */
export function resumenStockBajo(items = []) {
  const agotadas = items.filter((i) => i.cantidad === 0).length;
  return { total: items.length, agotadas, bajas: items.length - agotadas };
}

/** Texto del aviso de la barra. «Stock bajo» no incluye las agotadas, igual que en el inicio y en existencias. */
export function textoAlertaStock({ bajas, agotadas }) {
  return [
    bajas > 0 && `${bajas} con stock bajo`,
    agotadas > 0 && `${agotadas} agotada(s)`,
  ].filter(Boolean).join(', ');
}

/** Baja un archivo que ya está en memoria (el navegador no permite pedirlo con un enlace: la API exige el token). */
export function guardarArchivo({ blob, nombre }) {
  const url = URL.createObjectURL(blob);
  const enlace = document.createElement('a');
  enlace.href = url;
  enlace.download = nombre;
  document.body.appendChild(enlace);
  enlace.click();
  enlace.remove();
  URL.revokeObjectURL(url);
}
