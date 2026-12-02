// Repositorio real: habla con la API REST (docs/openapi.yaml). Las páginas nunca llaman a fetch directamente.
import { toQuery } from '../api/httpClient.js';

export function createApiRepository(http) {
  return {
    getMe: () => http.get('/me'),
    listSucursales: () => http.get('/sucursales'),

    buscarPrendas: (filtros) => http.get(`/prendas${toQuery(filtros)}`),
    getPrenda: (id) => http.get(`/prendas/${id}`),
    getPrendaPorCodigo: (codigo) => http.get(`/prendas/codigo/${encodeURIComponent(codigo)}`),
    crearPrenda: (datos) => http.post('/prendas', datos),
    actualizarPrenda: (id, datos) => http.put(`/prendas/${id}`, datos),
    desactivarPrenda: (id) => http.del(`/prendas/${id}`),
    // POST /prendas/{id}/foto (multipart, campo `foto`): devuelve la ficha con su nueva foto_url
    subirFoto: (id, archivo) => {
      const datos = new FormData();
      datos.append('foto', archivo);
      return http.post(`/prendas/${id}/foto`, datos);
    },

    listInventario: (filtros) => http.get(`/inventario${toQuery(filtros)}`),
    fijarExistencia: (datos) => http.put('/inventario', datos),

    // Notificaciones: cada persona solo ve y marca las suyas (la API lo filtra por el token)
    listNotificaciones: (filtros) => http.get(`/notificaciones${toQuery(filtros)}`),
    resumenNotificaciones: () => http.get('/notificaciones/resumen'),
    marcarNotificacionLeida: (id) => http.patch(`/notificaciones/${id}/leida`),
    marcarNotificacionesLeidas: () => http.post('/notificaciones/marcar-leidas'),

    // Traspasos entre sucursales: la API filtra por rol (el gerente solo ve los de su sucursal)
    listTraspasos: (filtros) => http.get(`/traspasos${toQuery(filtros)}`),
    getTraspaso: (id) => http.get(`/traspasos/${id}`),
    cambiarEstadoTraspaso: (id, estado) => http.patch(`/traspasos/${id}/estado`, { estado }),
  };
}
