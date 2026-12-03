// Existencias por sucursal: cifras del resumen y filtros de la tabla, sin interfaz.
// La API devuelve todas las existencias de la sucursal; el resumen se calcula sobre todas
// y los filtros (texto y estado) solo deciden qué filas se ven en la tabla.

export const ESTADOS_STOCK = {
  '': 'Todas',
  bajo: 'Stock bajo',
  agotado: 'Agotadas',
  alerta: 'Bajo o agotadas',
};

export const esAgotada = (f) => f.cantidad === 0;
export const esBaja = (f) => f.cantidad > 0 && f.cantidad <= f.umbral_alerta;

/** Cifras de las tarjetas: piezas, prendas distintas, filas con stock bajo y agotadas. */
export function resumenExistencias(filas) {
  return {
    piezas: filas.reduce((s, f) => s + f.cantidad, 0),
    prendas: new Set(filas.map((f) => f.id_prenda)).size,
    bajas: filas.filter(esBaja).length,
    agotadas: filas.filter(esAgotada).length,
  };
}

const CUMPLE = {
  '': () => true,
  bajo: esBaja,
  agotado: esAgotada,
  alerta: (f) => esBaja(f) || esAgotada(f),
};

/** Filas que se ven: `q` busca en código, prenda, talla y color; `estado` es una clave de ESTADOS_STOCK. */
export function filtrarExistencias(filas, { q = '', estado = '' } = {}) {
  const texto = q.trim().toLowerCase();
  const cumple = CUMPLE[estado] ?? CUMPLE[''];
  return filas.filter((f) => cumple(f) && (!texto
    || [f.codigo_barras, f.descripcion, f.talla, f.color].some((v) => String(v ?? '').toLowerCase().includes(texto))));
}

/** Al tocar una tarjeta: si su filtro ya está puesto se quita; si no, se pone. */
export const alternarEstado = (actual, elegido) => (actual === elegido ? '' : elegido);
