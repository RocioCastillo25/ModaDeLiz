// Notificaciones (avisos de traspasos) de la persona que inició sesión, sin interfaz.
// La API (GET /notificaciones) solo devuelve los avisos propios; aquí se decide cómo mostrarlos.

/** Etiqueta y tono de cada tipo de aviso (el tono usa las clases .badge de styles.css). */
export const TIPO_AVISO = {
  TRASPASO_SOLICITADO: { texto: 'Nueva solicitud', tono: 'bajo' },
  TRASPASO_APROBADO: { texto: 'Aprobado', tono: 'info' },
  TRASPASO_RECHAZADO: { texto: 'Rechazado', tono: 'agotado' },
  TRASPASO_EN_CAMINO: { texto: 'En camino', tono: 'info' },
  TRASPASO_RECIBIDO: { texto: 'Recibido', tono: 'ok' },
};

export const textoTipo = (tipo) => TIPO_AVISO[tipo]?.texto ?? 'Aviso';
export const tonoTipo = (tipo) => TIPO_AVISO[tipo]?.tono ?? 'info';

/** A dónde lleva el aviso: el traspaso que lo originó (pantalla de la mesa de control). */
export const enlaceAviso = (aviso) => (aviso.id_traspaso ? `/traspasos/${aviso.id_traspaso}` : null);

const relativo = new Intl.RelativeTimeFormat('es-MX', { numeric: 'auto' });
const fechaCorta = new Intl.DateTimeFormat('es-MX', { dateStyle: 'medium', timeStyle: 'short' });

/** "hace 5 minutos", "ayer"…; después de una semana, la fecha. `ahora` se puede fijar en las pruebas. */
export function cuando(iso, ahora = Date.now()) {
  const min = Math.round((new Date(iso).getTime() - ahora) / 60000);
  if (min > -1) return 'ahora';
  if (min > -60) return relativo.format(min, 'minute');
  if (min > -24 * 60) return relativo.format(Math.round(min / 60), 'hour');
  if (min > -7 * 24 * 60) return relativo.format(Math.round(min / 1440), 'day');
  return fechaCorta.format(new Date(iso));
}

export const fechaCompleta = (iso) => fechaCorta.format(new Date(iso));

/** Texto del contador de la campana: hasta 99, luego "99+". */
export const textoContador = (n) => (n > 99 ? '99+' : String(n));

/** Cada cuánto se consulta el número de avisos sin leer (la API no avisa en tiempo real). */
export const INTERVALO_CONSULTA_MS = 60 * 1000;
