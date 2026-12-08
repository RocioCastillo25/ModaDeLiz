// Reglas de la mesa de control de traspasos (WEB-03 / RF-11), sin interfaz.
// Replican las de la API (api/src/domain/traspasos.js) solo para mostrar los botones que corresponden
// y para el modo demo; la API sigue siendo quien decide (responde 403 o 409 si algo no procede).

export const TEXTO_ESTADO = {
  SOLICITADO: 'Solicitado',
  APROBADO: 'Aprobado',
  RECHAZADO: 'Rechazado',
  EN_CAMINO: 'En camino',
  RECIBIDO: 'Recibido',
};

// Color de la etiqueta de cada estado (clases .badge de styles.css)
export const TONO_ESTADO = {
  SOLICITADO: 'bajo',
  APROBADO: 'info',
  RECHAZADO: 'agotado',
  EN_CAMINO: 'info',
  RECIBIDO: 'ok',
};

// SOLICITADO -> APROBADO | RECHAZADO; APROBADO -> EN_CAMINO; EN_CAMINO -> RECIBIDO. RECHAZADO y RECIBIDO son finales.
export const TRANSICIONES = {
  SOLICITADO: ['APROBADO', 'RECHAZADO'],
  APROBADO: ['EN_CAMINO'],
  RECHAZADO: [],
  EN_CAMINO: ['RECIBIDO'],
  RECIBIDO: [],
};

export const transicionValida = (de, a) => (TRANSICIONES[de] || []).includes(a);

/** Visibilidad: la administradora ve todos; el gerente, los de su sucursal (origen o destino); el empleado, los que pidió. */
export function puedeVer(usuario, traspaso) {
  if (usuario.rol === 'administrador') return true;
  if (usuario.rol === 'gerente') {
    return traspaso.id_sucursal_origen === usuario.sucursalId || traspaso.id_sucursal_destino === usuario.sucursalId;
  }
  return traspaso.usuario_solicita === usuario.id;
}

/**
 * Quién puede llevar el traspaso al estado `nuevo`:
 *  - APROBADO / RECHAZADO: gerente de la sucursal de origen o de destino, o administradora; nunca quien lo solicitó.
 *  - EN_CAMINO: gerente de la sucursal de origen (la que envía) o administradora.
 *  - RECIBIDO: gerente de la sucursal de destino (la que recibe) o administradora.
 *  - El empleado no cambia estados.
 */
export function puedeCambiarEstado(usuario, traspaso, nuevo) {
  if (usuario.rol !== 'administrador' && usuario.rol !== 'gerente') return false;
  const decide = nuevo === 'APROBADO' || nuevo === 'RECHAZADO';
  if (decide && usuario.id === traspaso.usuario_solicita) return false;
  if (usuario.rol === 'administrador') return nuevo in TEXTO_ESTADO;

  switch (nuevo) {
    case 'APROBADO':
    case 'RECHAZADO':
      return usuario.sucursalId === traspaso.id_sucursal_origen || usuario.sucursalId === traspaso.id_sucursal_destino;
    case 'EN_CAMINO':
      return usuario.sucursalId === traspaso.id_sucursal_origen;
    case 'RECIBIDO':
      return usuario.sucursalId === traspaso.id_sucursal_destino;
    default:
      return false;
  }
}

// Texto del botón de cada cambio de estado. Rechazar no se puede deshacer y recibir mueve el inventario:
// ambos piden confirmación antes de enviarse.
const ACCIONES = {
  APROBADO: { texto: 'Aprobar', confirmar: false },
  RECHAZADO: { texto: 'Rechazar', confirmar: true, peligro: true },
  EN_CAMINO: { texto: 'Marcar en camino', confirmar: false },
  RECIBIDO: { texto: 'Marcar recibido', confirmar: true },
};

/** Botones que el usuario puede usar ahora en este traspaso: [{ estado, texto, confirmar, peligro? }]. */
export function accionesDisponibles(usuario, traspaso) {
  return (TRANSICIONES[traspaso.estado] || [])
    .filter((estado) => puedeCambiarEstado(usuario, traspaso, estado))
    .map((estado) => ({ estado, ...ACCIONES[estado] }));
}

// Estados que todavía no terminan (en curso)
export const ABIERTOS = ['SOLICITADO', 'APROBADO', 'EN_CAMINO'];

// Vistas del filtro de estado que no son un estado de la API: se calculan en la página.
export const VISTAS = {
  accion: 'Esperan tu acción',
  abiertos: 'En curso (sin cerrar)',
};

/** Estado que se pide a la API: las vistas traen todos y se filtran aquí. */
export const estadoParaApi = (estado) => (estado in VISTAS ? '' : estado);

/** Aplica la vista (accion o abiertos) a la lista; con un estado normal la deja igual. */
export function filtrarPorVista(usuario, lista, estado) {
  if (estado === 'accion') return lista.filter((t) => accionesDisponibles(usuario, t).length > 0);
  if (estado === 'abiertos') return lista.filter((t) => ABIERTOS.includes(t.estado));
  return lista;
}

export const totalPiezas = (traspaso) => (traspaso.detalle || []).reduce((suma, d) => suma + d.cantidad, 0);

/** Qué falta para avanzar, para quien no puede actuar; null si el traspaso ya terminó. */
export function quienSigue(traspaso) {
  switch (traspaso.estado) {
    case 'SOLICITADO': return 'Pendiente de aprobación';
    case 'APROBADO': return `${traspaso.sucursal_origen} debe enviarlo`;
    case 'EN_CAMINO': return `${traspaso.sucursal_destino} debe recibirlo`;
    default: return null;
  }
}
