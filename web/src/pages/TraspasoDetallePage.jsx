import { useState } from 'react';
import { Link, useOutletContext, useParams } from 'react-router-dom';
import { useAuth } from '../auth/AuthProvider';
import { useCarga } from '../components/useCarga';
import { Cargando, ErrorMensaje } from '../components/Estados';
import EstadoTraspaso, { formatoFecha } from '../components/EstadoTraspaso';
import { TEXTO_ESTADO, accionesDisponibles, quienSigue, totalPiezas } from './traspasos';

// Qué pasa al confirmar, para que nadie rechace o reciba sin saberlo
const AVISO_CONFIRMACION = {
  RECHAZADO: 'Al rechazar, el traspaso termina y no se puede reabrir. ¿Rechazarlo?',
  RECIBIDO: 'Al marcarlo como recibido, las piezas se restan del origen y se suman al destino. ¿Confirmas que ya llegaron?',
};

export default function TraspasoDetallePage() {
  const { id } = useParams();
  const { repo, usuario } = useAuth();
  const traspaso = useCarga(() => repo.getTraspaso(id), [repo, id]);
  const [guardando, setGuardando] = useState(false);
  const [error, setError] = useState('');
  const [exito, setExito] = useState('');
  const [pendiente, setPendiente] = useState(null); // acción que espera confirmación
  // El menú lateral cuenta los traspasos que esperan acción: se le avisa después de cada cambio
  const { recargarPendientes } = useOutletContext() ?? {};

  if (traspaso.cargando && !traspaso.datos) return <Cargando />;
  if (traspaso.error) return <ErrorMensaje mensaje={traspaso.error} onReintentar={traspaso.recargar} />;

  const t = traspaso.datos;
  const acciones = accionesDisponibles(usuario, t);
  const siguiente = quienSigue(t);

  async function ejecutar(accion) {
    setPendiente(null);
    setError('');
    setExito('');
    setGuardando(true);
    try {
      await repo.cambiarEstadoTraspaso(t.id, accion.estado);
      setExito(`Traspaso #${t.id}: ahora está ${TEXTO_ESTADO[accion.estado].toLowerCase()}.`);
    } catch (e) {
      setError(e.message); // 403 y 409 traen el motivo (p. ej. el origen ya no tiene las piezas)
    } finally {
      setGuardando(false);
      traspaso.recargar();
      recargarPendientes?.();
    }
  }

  const alPulsar = (accion) => (accion.confirmar ? setPendiente(accion) : ejecutar(accion));

  return (
    <section>
      <Link to="/traspasos" className="volver">← Volver a traspasos</Link>
      <div className="encabezado">
        <h1>Traspaso #{t.id}</h1>
        <EstadoTraspaso estado={t.estado} />
      </div>

      {exito && <p className="mensaje exito" role="status">{exito}</p>}
      {error && <p className="mensaje falla" role="alert">{error}</p>}

      <div className="tarjeta datos">
        <dl>
          <dt>Sale de</dt><dd>{t.sucursal_origen}</dd>
          <dt>Llega a</dt><dd>{t.sucursal_destino}</dd>
          <dt>Solicitó</dt><dd>{t.solicitante} · {formatoFecha(t.fecha_solicitud)}</dd>
          <dt>Decidió</dt><dd>{t.aprobador ?? '—'}</dd>
          <dt>Última actualización</dt><dd>{formatoFecha(t.fecha_actualizacion)}</dd>
          <dt>Total</dt><dd>{totalPiezas(t)} pieza(s)</dd>
        </dl>
      </div>

      <div className="tabla-contenedor tarjeta">
        <table>
          <thead><tr><th>Código</th><th>Prenda</th><th>Talla</th><th>Color</th><th className="num">Piezas</th></tr></thead>
          <tbody>
            {t.detalle.map((d, i) => (
              <tr key={`${d.id_prenda}-${d.talla}-${d.color}-${i}`}>
                <td className="mono">{d.codigo_barras}</td>
                <td><Link to={`/prendas/${d.id_prenda}`}>{d.descripcion}</Link></td>
                <td>{d.talla}</td><td>{d.color}</td><td className="num">{d.cantidad}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {pendiente ? (
        <div className="tarjeta confirmacion" role="alertdialog" aria-label="Confirmar acción">
          <p>{AVISO_CONFIRMACION[pendiente.estado]}</p>
          <div className="acciones">
            <button type="button" className={`btn ${pendiente.peligro ? 'peligro' : ''}`} onClick={() => ejecutar(pendiente)} disabled={guardando}>
              Sí, {pendiente.texto.toLowerCase()}
            </button>
            <button type="button" className="btn secundario" onClick={() => setPendiente(null)}>Cancelar</button>
          </div>
        </div>
      ) : (
        <div className="acciones">
          {acciones.map((a) => (
            <button key={a.estado} type="button" className={`btn ${a.peligro ? 'peligro' : ''}`} disabled={guardando} onClick={() => alPulsar(a)}>
              {a.texto}
            </button>
          ))}
          {acciones.length === 0 && siguiente && <p className="texto-secundario">{siguiente}. No tienes acciones disponibles aquí.</p>}
        </div>
      )}
    </section>
  );
}
