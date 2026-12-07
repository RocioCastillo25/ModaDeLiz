import { Navigate, Route, Routes } from 'react-router-dom';
import { useAuth } from './auth/AuthProvider';
import Layout from './components/Layout';
import { Cargando, ErrorMensaje } from './components/Estados';
import LoginDemoPage from './pages/LoginDemoPage';
import CatalogoPage from './pages/CatalogoPage';
import InicioPage from './pages/InicioPage';
import ExistenciasPage from './pages/ExistenciasPage';
import PrendaDetallePage from './pages/PrendaDetallePage';
import PrendaFormPage from './pages/PrendaFormPage';
import CargaInventarioPage from './pages/CargaInventarioPage';
import UsuariosPage from './pages/UsuariosPage';
import UsuarioFormPage from './pages/UsuarioFormPage';
import HistorialPage from './pages/HistorialPage';
import TraspasosPage from './pages/TraspasosPage';
import TraspasoDetallePage from './pages/TraspasoDetallePage';
import ReportesPage from './pages/ReportesPage';

export default function App() {
  const { cargando, error, demo, usuario } = useAuth();

  if (cargando) return <div className="centro"><Cargando texto="Iniciando sesión…" /></div>;
  if (error) return <div className="centro"><ErrorMensaje mensaje={error} onReintentar={() => window.location.reload()} /></div>;
  if (demo && !usuario) return <LoginDemoPage />;

  // La web es para administradora y gerentes; los empleados usan la app móvil.
  if (usuario.rol === 'empleado') {
    return (
      <div className="centro">
        <div className="tarjeta aviso">
          <h2>Usa la app móvil</h2>
          <p>Tu cuenta es de empleado. Consulta y descuenta existencias desde la app CheckLizz en tu celular.</p>
        </div>
      </div>
    );
  }

  return (
    <Routes>
      <Route element={<Layout />}>
        <Route index element={<InicioPage />} />
        <Route path="catalogo" element={<CatalogoPage />} />
        <Route path="prendas/nueva" element={<PrendaFormPage />} />
        <Route path="prendas/:id" element={<PrendaDetallePage />} />
        <Route path="prendas/:id/editar" element={<PrendaFormPage />} />
        <Route path="existencias" element={<ExistenciasPage />} />
        <Route path="existencias/:id/historial" element={<HistorialPage />} />
        <Route path="traspasos" element={<TraspasosPage />} />
        <Route path="traspasos/:id" element={<TraspasoDetallePage />} />
        <Route path="reportes" element={<ReportesPage />} />
        <Route path="carga" element={<CargaInventarioPage />} />
        {/* Gestión de usuarios: solo la administradora (la API también lo exige) */}
        {usuario.rol === 'administrador' && (
          <>
            <Route path="usuarios" element={<UsuariosPage />} />
            <Route path="usuarios/nuevo" element={<UsuarioFormPage />} />
            <Route path="usuarios/:id/editar" element={<UsuarioFormPage />} />
          </>
        )}
        <Route path="*" element={<Navigate to="/" replace />} />
      </Route>
    </Routes>
  );
}
