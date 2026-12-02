import { TEXTO_ESTADO, TONO_ESTADO } from '../pages/traspasos';

// Etiqueta de color con el estado del traspaso (el texto va siempre, no solo el color)
export default function EstadoTraspaso({ estado }) {
  return <span className={`badge ${TONO_ESTADO[estado] ?? ''}`}>{TEXTO_ESTADO[estado] ?? estado}</span>;
}

export const formatoFecha = (iso) =>
  new Date(iso).toLocaleString('es-MX', { dateStyle: 'medium', timeStyle: 'short' });
