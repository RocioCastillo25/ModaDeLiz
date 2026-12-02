import { Link, useLocation, useNavigate } from 'react-router-dom';

/**
 * Enlace "← Volver" que regresa a la pantalla de donde se llegó, con sus filtros.
 * Quien enlaza deja { volver: { a, texto } } en el state (ver `estadoVolver`).
 * Si no hay state pero sí historial dentro de la web, regresa un paso; si se entró directo
 * por la URL, va a la ruta por defecto.
 */
export default function Volver({ a, texto }) {
  const { state } = useLocation();
  const navigate = useNavigate();

  if (state?.volver) return <Link to={state.volver.a} className="volver">← {state.volver.texto}</Link>;
  if (window.history.state?.idx > 0) {
    return <button type="button" className="volver btn-volver" onClick={() => navigate(-1)}>← Volver</button>;
  }
  return <Link to={a} className="volver">← {texto}</Link>;
}

/** State para un enlace que debe poder regresar a la pantalla actual (ruta y filtros). */
export const estadoVolver = (location, texto) => ({ volver: { a: location.pathname + location.search, texto } });
