import { useState } from 'react';
import { NavLink, Outlet, useLocation } from 'react-router-dom';
import { useAuth } from '../auth/AuthProvider';
import { gruposPara } from '../auth/menu';
import { useCarga } from './useCarga';
import { accionesDisponibles } from '../pages/traspasos';
feature/web-notificaciones
import Campana from './Campana';

import AlertaStockBajo from './AlertaStockBajo';
develop

const ROL_TEXTO = { administrador: 'Administradora', gerente: 'Gerente' };

// Estructura de la web: barra superior (marca y sesión) + menú lateral agrupado + contenido.
export default function Layout() {
  const { usuario, logout, demo, repo } = useAuth();
  const { pathname } = useLocation();
  const [version, setVersion] = useState(0);

  // Traspasos que esperan una acción de esta persona. Se recalcula al cambiar de pantalla
  // o cuando una pantalla lo pide (por ejemplo, después de aprobar uno).
  const traspasos = useCarga(() => repo.listTraspasos({}), [repo, pathname, version]);
  const contadores = {
    traspasos: (traspasos.datos ?? []).filter((t) => accionesDisponibles(usuario, t).length > 0).length,
  };
  const recargarPendientes = () => setVersion((v) => v + 1);

  return (
    <div className="app">
      <header className="barra">
        <div className="marca">
          <img src="/logo.png" alt="" width="40" height="40" />
          <span>CheckLizz</span>
          {demo && <span className="chip">Modo demo</span>}
        </div>
        <div className="usuario">
    feature/web-notificaciones
          <Campana />
          <AlertaStockBajo />
    develop
          <span>
            <strong>{usuario.nombre}</strong>
            <span className="texto-secundario"> · {ROL_TEXTO[usuario.rol]}</span>
          </span>
          <button className="btn secundario" onClick={logout}>Cerrar sesión</button>
        </div>
      </header>

      <div className="cuerpo">
        <nav className="menu" aria-label="Menú principal">
          {gruposPara(usuario.rol).map((g) => (
            <div key={g.grupo} className="menu-grupo">
              <span className="menu-titulo">{g.grupo}</span>
              {g.enlaces.map((e) => {
                const n = e.contador ? contadores[e.contador] : 0;
                return (
                  <NavLink key={e.to} to={e.to} end={e.end}>
                    <span>{e.texto}</span>
                    {n > 0 && <span className="contador" aria-label={`${n} pendiente(s)`}>{n}</span>}
                  </NavLink>
                );
              })}
            </div>
          ))}
        </nav>
        <main className="contenido">
          <Outlet context={{ recargarPendientes }} />
        </main>
      </div>
    </div>
  );
}
