import { Link, useLocation, useSearchParams } from 'react-router-dom';
import { useAuth } from '../auth/AuthProvider';
import { useCarga } from '../components/useCarga';
import { Cargando, ErrorMensaje, Vacio } from '../components/Estados';
import Existencia from '../components/Existencia';
import { estadoVolver } from '../components/Volver';
import { ESTADOS_STOCK, alternarEstado, filtrarExistencias, resumenExistencias } from './existencias';

// Cifras de la sucursal. Las tarjetas de stock bajo y de agotadas son filtros: cada una pone (o quita) el suyo.
function Resumen({ cifras, estado, onEstado }) {
  return (
    <div className="resumen">
      <div className="tarjeta cifra">
        <span className="cifra-valor">{cifras.piezas}</span>
        <span className="cifra-etiqueta">Piezas</span>
      </div>
      <div className="tarjeta cifra">
        <span className="cifra-valor">{cifras.prendas}</span>
        <span className="cifra-etiqueta">Prendas distintas</span>
      </div>
      <button type="button" className="tarjeta cifra bajo" aria-pressed={estado === 'bajo'} onClick={() => onEstado('bajo')}>
        <span className="cifra-valor">{cifras.bajas}</span>
        <span className="cifra-etiqueta">Con stock bajo</span>
      </button>
      <button type="button" className="tarjeta cifra agotado" aria-pressed={estado === 'agotado'} onClick={() => onEstado('agotado')}>
        <span className="cifra-valor">{cifras.agotadas}</span>
        <span className="cifra-etiqueta">Agotadas</span>
      </button>
    </div>
  );
}

// Existencias detalladas por prenda + talla + color. Un gerente solo ve su sucursal (la API lo fuerza).
// Los filtros viven en la URL: se conservan al ir a una ficha y volver, y se pueden compartir.
export default function ExistenciasPage() {
  const { repo, usuario } = useAuth();
  const location = useLocation();
  const esAdmin = usuario.rol === 'administrador';
  const [params, setParams] = useSearchParams();
  const sucursalId = esAdmin ? params.get('sucursal') ?? '' : String(usuario.sucursalId);
  const q = params.get('q') ?? '';
  const estado = ESTADOS_STOCK[params.get('estado')] ? params.get('estado') : '';

  const poner = (clave, valor) => {
    const p = new URLSearchParams(params);
    if (valor) p.set(clave, valor); else p.delete(clave);
    setParams(p, { replace: true });
  };
  const hayFiltros = q || estado || (esAdmin && sucursalId);

  const sucursales = useCarga(() => repo.listSucursales(), [repo]);
  const filas = useCarga(() => repo.listInventario({ sucursalId }), [repo, sucursalId]);
  const visibles = filas.datos ? filtrarExistencias(filas.datos, { q, estado }) : [];

  return (
    <section>
      <div className="encabezado">
        <h1>Existencias por sucursal</h1>
      </div>

      <div className="tarjeta filtros" role="search">
        <label className="campo ancho">
          <span>Buscar</span>
          <input type="search" placeholder="Código, prenda, talla o color…" value={q} onChange={(e) => poner('q', e.target.value)} />
        </label>
        <label className="campo">
          <span>Sucursal</span>
          <select value={sucursalId} onChange={(e) => poner('sucursal', e.target.value)} disabled={!esAdmin}>
            {esAdmin && <option value="">Todas</option>}
            {sucursales.datos?.map((s) => <option key={s.id} value={s.id}>{s.nombre}</option>)}
          </select>
        </label>
        <label className="campo">
          <span>Mostrar</span>
          <select value={estado} onChange={(e) => poner('estado', e.target.value)}>
            {Object.entries(ESTADOS_STOCK).map(([valor, texto]) => <option key={valor} value={valor}>{texto}</option>)}
          </select>
        </label>
        {hayFiltros && <button className="btn secundario" onClick={() => setParams({}, { replace: true })}>Limpiar</button>}
      </div>

      {filas.datos && (
        <Resumen cifras={resumenExistencias(filas.datos)} estado={estado} onEstado={(e) => poner('estado', alternarEstado(estado, e))} />
      )}

      {filas.cargando && !filas.datos && <Cargando />}
      {filas.error && <ErrorMensaje mensaje={filas.error} onReintentar={filas.recargar} />}
      {filas.datos && visibles.length === 0 && <Vacio texto="No hay existencias con estos filtros." />}
      {filas.datos && visibles.length > 0 && (
        <div className="tabla-contenedor tarjeta">
          <table className="tabla-existencias">
            <thead>
              <tr><th>Código</th><th>Prenda</th><th>Sucursal</th><th>Talla</th><th>Color</th><th className="num">Piezas</th><th><span className="oculto-visual">Historial</span></th></tr>
            </thead>
            <tbody>
              {visibles.map((f) => (
                <tr key={f.id}>
                  <td className="mono">{f.codigo_barras}</td>
                  <td><Link to={`/prendas/${f.id_prenda}`} state={estadoVolver(location, 'Volver a existencias')}>{f.descripcion}</Link></td>
                  <td>{f.sucursal}</td>
                  <td>{f.talla}</td>
                  <td>{f.color}</td>
                  <td className="num"><Existencia cantidad={f.cantidad} umbral={f.umbral_alerta} /></td>
                  <td>
                    <Link to={`/existencias/${f.id}/historial`} state={{ fila: f, ...estadoVolver(location, 'Volver a existencias') }}
                      className="enlace-historial" aria-label={`Historial de ${f.descripcion} talla ${f.talla} ${f.color} en ${f.sucursal}`}>
                      Historial
                    </Link>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          <p className="pie">
            {visibles.length === filas.datos.length ? `${visibles.length} registro(s)` : `${visibles.length} de ${filas.datos.length} registro(s)`}
            {' · '}{visibles.reduce((s, f) => s + f.cantidad, 0)} pieza(s)
          </p>
        </div>
      )}
    </section>
  );
}
