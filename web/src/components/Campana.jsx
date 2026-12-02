import { useCallback, useEffect, useRef, useState } from 'react';
import { useLocation, useNavigate } from 'react-router-dom';
import { useAuth } from '../auth/AuthProvider';
import {
  INTERVALO_CONSULTA_MS, cuando, enlaceAviso, fechaCompleta, textoContador, textoTipo, tonoTipo,
} from '../pages/notificaciones';

const LIMITE = 30;

// Campana de avisos en la barra superior: muestra cuántos hay sin leer y, al abrirla,
// la lista de los más recientes. Abrir un aviso lo marca como leído y lleva a su traspaso.
// La API no empuja avisos, así que el contador se consulta cada minuto, al volver a la pestaña
// y al cambiar de pantalla.
export default function Campana() {
  const { repo } = useAuth();
  const navigate = useNavigate();
  const { pathname } = useLocation();
  const [noLeidas, setNoLeidas] = useState(0);
  const [abierta, setAbierta] = useState(false);
  const [lista, setLista] = useState({ cargando: false, datos: null, error: null });
  const [soloNoLeidas, setSoloNoLeidas] = useState(false);
  const contenedor = useRef(null);
  const boton = useRef(null);

  const consultarResumen = useCallback(() => {
    repo.resumenNotificaciones().then((r) => setNoLeidas(r.no_leidas)).catch(() => {});
  }, [repo]);

  const cargarLista = useCallback(() => {
    setLista((l) => ({ ...l, cargando: true, error: null }));
    repo.listNotificaciones({ limite: LIMITE, soloNoLeidas: soloNoLeidas || undefined })
      .then((datos) => setLista({ cargando: false, datos, error: null }))
      .catch((e) => setLista({ cargando: false, datos: null, error: e.message }));
  }, [repo, soloNoLeidas]);

  // Contador: al cargar, al cambiar de pantalla, cada minuto y al volver a la pestaña
  useEffect(() => { consultarResumen(); }, [consultarResumen, pathname]);
  useEffect(() => {
    const t = setInterval(() => { if (!document.hidden) consultarResumen(); }, INTERVALO_CONSULTA_MS);
    const alVolver = () => { if (!document.hidden) consultarResumen(); };
    document.addEventListener('visibilitychange', alVolver);
    return () => { clearInterval(t); document.removeEventListener('visibilitychange', alVolver); };
  }, [consultarResumen]);

  useEffect(() => { if (abierta) cargarLista(); }, [abierta, cargarLista]);

  // Cerrar con Escape (devolviendo el foco a la campana) o al hacer clic fuera
  useEffect(() => {
    if (!abierta) return undefined;
    const tecla = (e) => { if (e.key === 'Escape') { setAbierta(false); boton.current?.focus(); } };
    const clic = (e) => { if (!contenedor.current?.contains(e.target)) setAbierta(false); };
    document.addEventListener('keydown', tecla);
    document.addEventListener('mousedown', clic);
    return () => { document.removeEventListener('keydown', tecla); document.removeEventListener('mousedown', clic); };
  }, [abierta]);

  useEffect(() => { setAbierta(false); }, [pathname]);

  async function abrirAviso(aviso) {
    if (!aviso.leida) {
      // Se marca en pantalla de inmediato; si la API falla, el siguiente resumen lo corrige
      setLista((l) => ({ ...l, datos: l.datos?.map((n) => (n.id === aviso.id ? { ...n, leida: true } : n)) }));
      setNoLeidas((n) => Math.max(0, n - 1));
      repo.marcarNotificacionLeida(aviso.id).catch(consultarResumen);
    }
    const destino = enlaceAviso(aviso);
    if (destino) navigate(destino);
  }

  async function marcarTodas() {
    try {
      await repo.marcarNotificacionesLeidas();
      setNoLeidas(0);
      cargarLista();
    } catch (e) {
      setLista((l) => ({ ...l, error: e.message }));
    }
  }

  const etiqueta = noLeidas > 0 ? `Avisos: ${noLeidas} sin leer` : 'Avisos: ninguno sin leer';

  return (
    <div className="campana" ref={contenedor}>
      <button ref={boton} type="button" className="campana-boton" aria-label={etiqueta} title={etiqueta}
        aria-haspopup="dialog" aria-expanded={abierta} onClick={() => setAbierta((v) => !v)}>
        <svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true">
          <path fill="currentColor" d="M12 22a2.5 2.5 0 0 0 2.45-2h-4.9A2.5 2.5 0 0 0 12 22Zm7-6V11a7 7 0 0 0-5.5-6.84V3.5a1.5 1.5 0 0 0-3 0v.66A7 7 0 0 0 5 11v5l-1.7 1.7a1 1 0 0 0 .7 1.7h16a1 1 0 0 0 .7-1.7Z" />
        </svg>
        {noLeidas > 0 && <span className="campana-contador" aria-hidden="true">{textoContador(noLeidas)}</span>}
      </button>

      {abierta && (
        <div className="campana-panel tarjeta" role="dialog" aria-label="Avisos">
          <div className="campana-cabeza">
            <strong>Avisos</strong>
            <label className="check campana-filtro">
              <input type="checkbox" checked={soloNoLeidas} onChange={(e) => setSoloNoLeidas(e.target.checked)} />
              Solo sin leer
            </label>
          </div>

          {lista.error && <p className="mensaje falla campana-estado" role="alert">{lista.error}</p>}
          {lista.cargando && !lista.datos && <p className="campana-estado texto-secundario" role="status">Cargando avisos…</p>}
          {lista.datos && lista.datos.length === 0 && (
            <p className="campana-estado texto-secundario">
              {soloNoLeidas ? 'No tienes avisos sin leer.' : 'Todavía no tienes avisos.'}
            </p>
          )}

          {lista.datos && lista.datos.length > 0 && (
            <ul className="campana-lista">
              {lista.datos.map((n) => (
                <li key={n.id}>
                  <button type="button" className={`aviso${n.leida ? '' : ' sin-leer'}`} onClick={() => abrirAviso(n)}>
                    {!n.leida && <span className="punto" aria-label="Sin leer" />}
                    <span className="aviso-cuerpo">
                      <span className="aviso-linea">
                        <span className={`badge ${tonoTipo(n.tipo)}`}>{textoTipo(n.tipo)}</span>
                        <time dateTime={n.creada_en} title={fechaCompleta(n.creada_en)}>{cuando(n.creada_en)}</time>
                      </span>
                      <span className="aviso-mensaje">{n.mensaje}</span>
                    </span>
                  </button>
                </li>
              ))}
            </ul>
          )}

          {noLeidas > 0 && (
            <div className="campana-pie">
              <button type="button" className="btn-enlace" onClick={marcarTodas}>Marcar todas como leídas</button>
            </div>
          )}
        </div>
      )}
    </div>
  );
}
