import { Link, useLocation, useParams } from 'react-router-dom';
import { useAuth, useRepo } from '../auth/AuthProvider';
import { useCarga } from '../components/useCarga';
import { Cargando, ErrorMensaje } from '../components/Estados';
import Existencia from '../components/Existencia';
import Aviso from '../components/Aviso';
import { urlFoto } from '../api/fotos';
import Volver from '../components/Volver';
import { textoTemporada } from './temporadas';

export default function PrendaDetallePage() {
  const { id } = useParams();
  const repo = useRepo();
  const { state } = useLocation();
  const { usuario } = useAuth();
  // Historial: la administradora en todas las sucursales; el gerente solo en la suya (como en Existencias)
  const veHistorialDe = (idSucursal) => usuario.rol === 'administrador' || (usuario.rol === 'gerente' && usuario.sucursalId === idSucursal);
  const prenda = useCarga(() => repo.getPrenda(id), [repo, id]);
  const sucursales = useCarga(() => repo.listSucursales(), [repo]);

  if (prenda.cargando || sucursales.cargando) return <Cargando />;
  if (prenda.error || sucursales.error) {
    return <ErrorMensaje mensaje={prenda.error || sucursales.error} onReintentar={() => { prenda.recargar(); sucursales.recargar(); }} />;
  }

  const p = prenda.datos;
  const total = p.existencias.reduce((s, e) => s + e.cantidad, 0);

  return (
    <section>
      <Volver a="/catalogo" texto="Volver al catálogo" />
      <div className="encabezado">
        <h1>{p.descripcion}</h1>
        <Link to={`/prendas/${p.id}/editar`} state={state?.volver ? { volver: state.volver } : undefined} className="btn secundario">Editar</Link>
      </div>
      <Aviso />

      <div className="ficha">
        <div className="tarjeta datos">
          {p.foto_url ? <img src={urlFoto(p.foto_url)} alt={p.descripcion} className="foto" /> : <div className="foto sin-foto">Sin foto</div>}
          <dl>
            <dt>Código de barras</dt><dd className="mono">{p.codigo_barras}</dd>
            <dt>Marca</dt><dd>{p.marca || '—'}</dd>
            <dt>Categoría</dt><dd>{p.categoria || '—'}</dd>
            <dt>Temporada</dt><dd>{textoTemporada(p.temporada)}</dd>
            <dt>Alerta de stock bajo</dt><dd>{p.umbral_alerta} pieza(s) o menos</dd>
            <dt>Existencia total</dt><dd><Existencia cantidad={total} umbral={p.umbral_alerta} /></dd>
          </dl>
        </div>

        <div className="sucursales">
          {sucursales.datos.map((s) => {
            const filas = p.existencias.filter((e) => e.id_sucursal === s.id);
            const puedeVerHistorial = veHistorialDe(s.id);
            return (
              <div key={s.id} className="tarjeta sucursal">
                <h3>{s.nombre}</h3>
                {filas.length === 0 ? (
                  <p className="texto-secundario">Sin registro en esta sucursal</p>
                ) : (
                  <table>
                    <thead><tr><th>Talla</th><th>Color</th><th className="num">Piezas</th>{puedeVerHistorial && <th><span className="oculto-visual">Historial</span></th>}</tr></thead>
                    <tbody>
                      {filas.map((e) => (
                        <tr key={e.id}>
                          <td>{e.talla}</td><td>{e.color}</td>
                          <td className="num"><Existencia cantidad={e.cantidad} umbral={p.umbral_alerta} /></td>
                          {puedeVerHistorial && (
                            <td>
                              <Link to={`/existencias/${e.id}/historial`} className="enlace-historial" aria-label={`Historial de talla ${e.talla} ${e.color} en ${s.nombre}`}
                                state={{
                                  fila: { ...e, id_prenda: p.id, descripcion: p.descripcion, sucursal: s.nombre, umbral_alerta: p.umbral_alerta },
                                  volver: { a: `/prendas/${p.id}`, texto: 'Volver a la ficha' },
                                }}>
                                Historial
                              </Link>
                            </td>
                          )}
                        </tr>
                      ))}
                    </tbody>
                  </table>
                )}
              </div>
            );
          })}
        </div>
      </div>
    </section>
  );
}
