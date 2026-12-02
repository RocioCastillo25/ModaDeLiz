// Cliente HTTP (patrón Decorator): envuelve fetch y agrega el token Bearer a cada petición.
// Traduce las respuestas de error de la API a un ApiError con un mensaje apto para el usuario.

export class ApiError extends Error {
  constructor(status, code, message, detalles) {
    super(message);
    this.status = status;
    this.code = code;
    this.detalles = detalles;
  }
}

const MENSAJES = {
  0: 'No hay conexión con el servidor. Revisa tu internet e intenta de nuevo.',
  401: 'Tu sesión expiró. Vuelve a iniciar sesión.',
  403: 'No tienes permiso para esta acción.',
  404: 'No se encontró lo que buscabas.',
  500: 'Ocurrió un error en el servidor. Intenta más tarde.',
};

/** Nombre de respaldo para una descarga: /reportes/stock-bajo?formato=xlsx -> stock-bajo.xlsx */
function nombreDePath(path) {
  const [ruta, consulta = ''] = path.split('?');
  const base = ruta.split('/').filter(Boolean).pop() || 'archivo';
  const formato = new URLSearchParams(consulta).get('formato');
  return formato ? `${base}.${formato}` : base;
}

export function createHttpClient({ baseUrl, getToken }) {
  async function request(method, path, body) {
    const token = await getToken();
    // Con FormData (subida de archivos) el navegador pone el Content-Type multipart con su boundary.
    const esArchivo = body instanceof FormData;
    let res;
    try {
      res = await fetch(`${baseUrl}${path}`, {
        method,
        headers: {
          ...(esArchivo ? {} : { 'Content-Type': 'application/json' }),
          ...(token ? { Authorization: `Bearer ${token}` } : {}),
        },
        body: body === undefined || esArchivo ? body : JSON.stringify(body),
      });
    } catch {
      throw new ApiError(0, 'SIN_CONEXION', MENSAJES[0]);
    }

    const data = await res.json().catch(() => null);
    if (!res.ok) {
      // 400 y 409 traen mensajes de negocio útiles (código duplicado, datos inválidos)
      const usarMensajeApi = res.status === 400 || res.status === 409;
      const mensaje = usarMensajeApi && data?.mensaje ? data.mensaje : MENSAJES[res.status] || MENSAJES[500];
      throw new ApiError(res.status, data?.error, mensaje, data?.detalles);
    }
    return data;
  }

  // Pide un archivo (reporte en PDF o Excel). Necesita el token, así que no se puede abrir como enlace:
  // se baja a memoria y la pantalla lo guarda. Devuelve { blob, nombre }.
  async function descargar(path) {
    const token = await getToken();
    let res;
    try {
      res = await fetch(`${baseUrl}${path}`, {
        method: 'GET',
        headers: token ? { Authorization: `Bearer ${token}` } : {},
      });
    } catch {
      throw new ApiError(0, 'SIN_CONEXION', MENSAJES[0]);
    }
    if (!res.ok) {
      const data = await res.json().catch(() => null);
      const usarMensajeApi = res.status === 400 || res.status === 409;
      const mensaje = usarMensajeApi && data?.mensaje ? data.mensaje : MENSAJES[res.status] || MENSAJES[500];
      throw new ApiError(res.status, data?.error, mensaje, data?.detalles);
    }
    const disposicion = res.headers.get('content-disposition') || '';
    return { blob: await res.blob(), nombre: /filename="?([^";]+)"?/i.exec(disposicion)?.[1] ?? nombreDePath(path) };
  }

  return {
    descargar,
    get: (path) => request('GET', path),
    post: (path, body) => request('POST', path, body),
    put: (path, body) => request('PUT', path, body),
    patch: (path, body) => request('PATCH', path, body),
    del: (path) => request('DELETE', path),
  };
}

/** Convierte un objeto de filtros en query string, omitiendo los vacíos. */
export function toQuery(params = {}) {
  const q = new URLSearchParams();
  Object.entries(params).forEach(([k, v]) => {
    if (v !== undefined && v !== null && String(v).trim() !== '') q.set(k, String(v).trim());
  });
  const s = q.toString();
  return s ? `?${s}` : '';
}
