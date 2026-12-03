import { useState } from 'react';
import { useAuth } from '../auth/AuthProvider';
import { FORMATOS_DESCARGA, guardarArchivo } from '../pages/reportes';

// Botones para bajar el reporte que se está viendo, con los mismos filtros, en PDF o Excel.
export default function DescargaReporte({ clave, filtros, deshabilitado = false }) {
  const { repo } = useAuth();
  const [bajando, setBajando] = useState('');
  const [error, setError] = useState('');

  async function bajar(formato) {
    setError('');
    setBajando(formato);
    try {
      guardarArchivo(await repo.descargarReporte(clave, filtros, formato));
    } catch (e) {
      setError(e.message);
    } finally {
      setBajando('');
    }
  }

  return (
    <div className="descarga">
      <div className="acciones">
        {FORMATOS_DESCARGA.map(({ formato, texto }) => (
          <button key={formato} type="button" className="btn secundario" disabled={deshabilitado || Boolean(bajando)} onClick={() => bajar(formato)}>
            {bajando === formato ? 'Preparando…' : texto}
          </button>
        ))}
      </div>
      {error && <p className="mensaje falla" role="alert">{error}</p>}
    </div>
  );
}
