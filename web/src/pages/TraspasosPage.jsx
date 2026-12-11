import { Link, useSearchParams } from 'react-router-dom';
import { useAuth } from '../auth/AuthProvider';
import { useCarga } from '../components/useCarga';
import { Cargando, ErrorMensaje, Vacio } from '../components/Estados';
import EstadoTraspaso, { formatoFecha } from '../components/EstadoTraspaso';
import { TEXTO_ESTADO, VISTAS, accionesDisponibles, estadoParaApi, filtrarPorVista, quienSigue, totalPiezas } from './traspasos';

// Mesa de control de traspasos entre sucursales. La administradora ve todos; un gerente, los de su sucursal.
// Los filtros viven en la URL (?estado=&sucursal=), así las cifras del inicio abren la lista ya filtrada.
export default function TraspasosPage() {
  const { repo, usuario } = useAuth();
  const esAdmin = usuario.rol === 'administrador';
  const [params, setParams] = useSearchParams();
  const estado = params.get('estado') ?? '';
  const sucursalId = esAdmin ? params.get('sucursal') ?? '' : '';
  const cambiar = (clave, valor) => {
    const nuevos = new URLSearchParams(params);
    if (valor) nuevos.set(clave, valor); else nuevos.delete(clave);
    setParams(nuevos, { replace: true });
  };

  const sucursales = useCarga(() => repo.listSucursales(), [repo]);
  const estadoApi = estadoParaApi(estado);
  const lista = useCarga(() => repo.listTraspasos({ estado: estadoApi, sucursalId }), [repo, estadoApi, sucursalId]);
  const visibles = lista.datos ? filtrarPorVista(usuario, lista.datos, estado) : [];

  // Los que esperan una acción de esta persona van contados arriba, para no buscarlos en la lista
  const porAtender = visibles.filter((t) => accionesDisponibles(usuario, t).length > 0).length;

  return (
    <section>
      <div className="encabezado">
        <h1>Traspasos entre sucursales</h1>
      </div>

      <div className="tarjeta filtros">
        <label className="campo">
          <span>Estado</span>
          <select value={estado} onChange={(e) => cambiar('estado', e.target.value)}>
            <option value="">Todos</option>
            {Object.entries(VISTAS).map(([clave, texto]) => <option key={clave} value={clave}>{texto}</option>)}
            {Object.entries(TEXTO_ESTADO).map(([clave, texto]) => <option key={clave} value={clave}>{texto}</option>)}
          </select>
        </label>
        {esAdmin && (
          <label className="campo">
            <span>Sucursal (origen o destino)</span>
            <select value={sucursalId} onChange={(e) => cambiar('sucursal', e.target.value)}>
              <option value="">Todas</option>
              {sucursales.datos?.map((s) => <option key={s.id} value={s.id}>{s.nombre}</option>)}
            </select>
          </label>
        )}
      </div>

      {lista.cargando && <Cargando />}
      {lista.error && <ErrorMensaje mensaje={lista.error} onReintentar={lista.recargar} />}
      {!lista.cargando && !lista.error && visibles.length === 0 && <Vacio texto="No hay traspasos con estos filtros." />}
      {!lista.cargando && !lista.error && visibles.length > 0 && (
        <>
          {porAtender > 0 && estado !== 'accion' && (
            <p className="mensaje info" role="status">
              {porAtender === 1 ? 'Hay 1 traspaso que espera tu acción.' : `Hay ${porAtender} traspasos que esperan tu acción.`}
            </p>
          )}
          <div className="tabla-contenedor tarjeta">
            <table>
              <thead>
                <tr>
                  <th>No.</th><th>Origen → destino</th><th>Estado</th>
                  <th className="num">Piezas</th><th>Solicitado</th><th>Pendiente</th>
                </tr>
              </thead>
              <tbody>
                {visibles.map((t) => (
                  <tr key={t.id}>
                    <td><Link to={`/traspasos/${t.id}`} aria-label={`Ver el traspaso #${t.id}`}>#{t.id}</Link></td>
                    <td className="celda-ruta">{t.sucursal_origen} → {t.sucursal_destino}</td>
                    <td><EstadoTraspaso estado={t.estado} /></td>
                    <td className="num">{totalPiezas(t)}</td>
                    <td>{formatoFecha(t.fecha_solicitud)}</td>
                    <td className="celda-pendiente">
                      {accionesDisponibles(usuario, t).length > 0
                        ? <strong>Te toca a ti</strong>
                        : <span className="texto-secundario">{quienSigue(t) ?? '—'}</span>}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
            <p className="pie">{visibles.length} traspaso(s)</p>
          </div>
        </>
      )}
    </section>
  );
}
