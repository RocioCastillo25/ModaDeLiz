import { Link, useLocation } from 'react-router-dom';
import { useAuth } from '../auth/AuthProvider';
import { useCarga } from '../components/useCarga';
import { Cargando, ErrorMensaje } from '../components/Estados';
import Existencia from '../components/Existencia';
import { estadoVolver } from '../components/Volver';
import { primerNombre, queToca, resumenInicio, saludo, totalPiezas } from './inicio';

const MAX_LISTA = 5;
const fechaLarga = new Intl.DateTimeFormat('es-MX', { weekday: 'long', day: 'numeric', month: 'long' });
const fechaCorta = new Intl.DateTimeFormat('es-MX', { day: 'numeric', month: 'short' });

// Inicio: lo que la persona debe atender hoy (traspasos que esperan su acción y prendas agotadas
// o por agotarse) y accesos rápidos. La administradora ve todas las sucursales; el gerente, la suya.
export default function InicioPage() {
  const { repo, usuario } = useAuth();
  const location = useLocation();
  const esAdmin = usuario.rol === 'administrador';

  const sucursales = useCarga(() => repo.listSucursales(), [repo]);
  const traspasos = useCarga(() => repo.listTraspasos({}), [repo]);
  const inventario = useCarga(() => repo.listInventario({ sucursalId: esAdmin ? '' : usuario.sucursalId }), [repo]);

  const nombreSucursal = sucursales.datos?.find((s) => s.id === usuario.sucursalId)?.nombre;
  const listo = traspasos.datos && inventario.datos;
  const r = listo ? resumenInicio({ usuario, traspasos: traspasos.datos, inventario: inventario.datos }) : null;
  const error = traspasos.error || inventario.error;
  const volver = estadoVolver(location, 'Volver al inicio');
  const ambito = esAdmin ? 'en todas las sucursales' : `en ${nombreSucursal ?? 'tu sucursal'}`;

  return (
    <section className="inicio">
      <div className="encabezado saludo-inicio">
        <div className="saludo-marca">
          <img src="/logo.webp" alt="Moda D'Liz, ropa y lencería" className="saludo-logo" />
          <div>
              <h1>{saludo()}, {primerNombre(usuario.nombre)}</h1>
            <p className="texto-secundario primera-mayuscula">
              {fechaLarga.format(new Date())} · {esAdmin ? 'Todas las sucursales' : nombreSucursal ?? 'Tu sucursal'}
            </p>
          </div>
        </div>
        <div className="acciones">
          <Link to="/prendas/nueva" className="btn secundario">+ Nueva prenda</Link>
          <Link to="/carga" className="btn secundario">Cargar inventario</Link>
        </div>
      </div>

      {error && <ErrorMensaje mensaje={error} onReintentar={() => { traspasos.recargar(); inventario.recargar(); }} />}
      {!listo && !error && <Cargando texto="Preparando tu resumen…" />}

      {r && (
        <>
          <div className="resumen">
            <Link to="/traspasos?estado=accion" className={`tarjeta cifra enlace-cifra${r.porAtender.length ? ' atender' : ''}`}>
              <span className="cifra-valor">{r.porAtender.length}</span>
              <span className="cifra-etiqueta">Traspasos esperan tu acción</span>
            </Link>
            <Link to="/traspasos?estado=abiertos" className="tarjeta cifra enlace-cifra">
              <span className="cifra-valor">{r.enCurso.length}</span>
              <span className="cifra-etiqueta">Traspasos en curso</span>
            </Link>
            <Link to="/existencias?estado=bajo" className="tarjeta cifra bajo enlace-cifra">
              <span className="cifra-valor">{r.bajas.length}</span>
              <span className="cifra-etiqueta">Con stock bajo</span>
            </Link>
            <Link to="/existencias?estado=agotado" className="tarjeta cifra agotado enlace-cifra">
              <span className="cifra-valor">{r.agotadas.length}</span>
              <span className="cifra-etiqueta">Agotadas</span>
            </Link>
          </div>

          <div className="inicio-paneles">
            <div className="tarjeta panel-inicio">
              <div className="panel-cabeza">
                <h2>Traspasos que esperan tu acción</h2>
                <Link to="/traspasos?estado=accion">Ver todos</Link>
              </div>
              {r.porAtender.length === 0 ? (
                <p className="texto-secundario panel-vacio">Nada pendiente. ¡Todo al día!</p>
              ) : (
                <ul className="lista-inicio">
                  {r.porAtender.slice(0, MAX_LISTA).map((t) => (
                    <li key={t.id}>
                      <Link to={`/traspasos/${t.id}`} className="fila-inicio">
                        <span>
                          <strong>#{t.id} {t.sucursal_origen} → {t.sucursal_destino}</strong>
                          <span className="texto-secundario">
                            {totalPiezas(t)} pieza(s) · pedido el {fechaCorta.format(new Date(t.fecha_solicitud))} por {t.solicitante}
                          </span>
                        </span>
                        <span className="badge info">{queToca(usuario, t)}</span>
                      </Link>
                    </li>
                  ))}
                </ul>
              )}
              {r.porAtender.length > MAX_LISTA && <p className="pie">Y {r.porAtender.length - MAX_LISTA} más.</p>}
            </div>

            <div className="tarjeta panel-inicio">
              <div className="panel-cabeza">
                <h2>Agotadas o por agotarse</h2>
                <Link to="/existencias?estado=alerta">Ver todas</Link>
              </div>
              {r.criticas.length === 0 ? (
                <p className="texto-secundario panel-vacio">Ninguna prenda está en su alerta de stock bajo {ambito}.</p>
              ) : (
                <ul className="lista-inicio">
                  {r.criticas.slice(0, MAX_LISTA).map((f) => (
                    <li key={f.id}>
                      <Link to={`/prendas/${f.id_prenda}`} state={volver} className="fila-inicio">
                        <span>
                          <strong>{f.descripcion}</strong>
                          <span className="texto-secundario">talla {f.talla} · {f.color}{esAdmin ? ` · ${f.sucursal}` : ''}</span>
                        </span>
                        <Existencia cantidad={f.cantidad} umbral={f.umbral_alerta} />
                      </Link>
                    </li>
                  ))}
                </ul>
              )}
              {r.criticas.length > MAX_LISTA && <p className="pie">Y {r.criticas.length - MAX_LISTA} más.</p>}
            </div>
          </div>
        </>
      )}
    </section>
  );
}
