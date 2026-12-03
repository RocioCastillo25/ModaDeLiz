// Página de inicio: lo que la persona debe atender hoy, sin interfaz.
// Junta traspasos (los que esperan su acción) y existencias (agotadas y con stock bajo).
import { accionesDisponibles, totalPiezas } from './traspasos.js';
import { esAgotada, esBaja } from './existencias.js';

/** "Buenos días" hasta las 12, "Buenas tardes" hasta las 19, luego "Buenas noches". */
export function saludo(fecha = new Date()) {
  const h = fecha.getHours();
  if (h < 12) return 'Buenos días';
  if (h < 19) return 'Buenas tardes';
  return 'Buenas noches';
}

/** Primer nombre para el saludo ("Dueña Moda de Liz" → "Dueña"). */
export const primerNombre = (nombre = '') => nombre.trim().split(/\s+/)[0] || '';

/**
 * Resumen del inicio.
 *  - porAtender: traspasos donde la persona tiene un botón (aprobar, enviar, recibir), del más antiguo al más nuevo,
 *    porque el que lleva más tiempo esperando va primero.
 *  - enCurso: traspasos abiertos (sin cerrar) que ve la persona.
 *  - agotadas / bajas: existencias en 0 y existencias entre 1 y su umbral.
 *  - criticas: agotadas primero y luego las de menos piezas; para la lista corta del inicio.
 */
export function resumenInicio({ usuario, traspasos = [], inventario = [] }) {
  const porAtender = traspasos
    .filter((t) => accionesDisponibles(usuario, t).length > 0)
    .sort((a, b) => a.fecha_solicitud.localeCompare(b.fecha_solicitud));
  const enCurso = traspasos.filter((t) => ['SOLICITADO', 'APROBADO', 'EN_CAMINO'].includes(t.estado));
  const agotadas = inventario.filter(esAgotada);
  const bajas = inventario.filter(esBaja);
  const criticas = [...agotadas, ...bajas].sort((a, b) => a.cantidad - b.cantidad
    || a.descripcion.localeCompare(b.descripcion, 'es'));
  return { porAtender, enCurso, agotadas, bajas, criticas };
}

/** Texto corto de la acción que espera un traspaso ("Aprobar o rechazar", "Marcar en camino"…). */
export function queToca(usuario, t) {
  const acciones = accionesDisponibles(usuario, t).map((a) => a.texto);
  if (acciones.length === 2) return `${acciones[0]} o ${acciones[1].toLowerCase()}`;
  return acciones[0] ?? '';
}

export { totalPiezas };
