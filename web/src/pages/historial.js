// Historial de movimientos de una existencia (prenda + talla + color en una sucursal), sin interfaz.
// La API devuelve hasta 100 movimientos, del más reciente al más antiguo.

export const TIPO_MOVIMIENTO = {
  alta: { texto: 'Alta', tono: 'ok', ayuda: 'Primera carga de esta prenda, talla y color en la sucursal' },
  venta: { texto: 'Venta', tono: 'info', ayuda: 'Pieza vendida desde la app' },
  traspaso: { texto: 'Traspaso', tono: 'bajo', ayuda: 'Piezas que salieron o llegaron por un traspaso recibido' },
  ajuste: { texto: 'Ajuste', tono: 'agotado', ayuda: 'Cantidad corregida a mano (carga o conteo)' },
};

export const textoMovimiento = (tipo) => TIPO_MOVIMIENTO[tipo]?.texto ?? tipo;
export const tonoMovimiento = (tipo) => TIPO_MOVIMIENTO[tipo]?.tono ?? 'info';

export const cambio = (m) => m.cantidad_nueva - m.cantidad_anterior;

/** "+3", "−1" (signo menos tipográfico) o "0". */
export function textoCambio(m) {
  const c = cambio(m);
  if (c > 0) return `+${c}`;
  if (c < 0) return `−${Math.abs(c)}`;
  return '0';
}

/** Cifras del encabezado: piezas que entraron, que salieron, vendidas y número de movimientos. */
export function resumenHistorial(movs) {
  let entradas = 0;
  let salidas = 0;
  let vendidas = 0;
  for (const m of movs) {
    const c = cambio(m);
    if (c > 0) entradas += c; else salidas += -c;
    if (m.tipo_movimiento === 'venta' && c < 0) vendidas += -c;
  }
  return { entradas, salidas, vendidas, movimientos: movs.length };
}

/** Filtra por tipo de movimiento ('' = todos). */
export const filtrarMovimientos = (movs, tipo = '') => (tipo ? movs.filter((m) => m.tipo_movimiento === tipo) : movs);

export const LIMITE_HISTORIAL = 100;
