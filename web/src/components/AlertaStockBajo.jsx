import { useEffect } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../auth/AuthProvider';
import { useCarga } from './useCarga';
import { resumenStockBajo } from '../pages/reportes';

const CADA_MS = 60_000;

// Aviso de stock bajo en la barra (RF-13): se actualiza solo cada minuto y lleva al reporte.
// Si la consulta falla no estorba: simplemente no se muestra (la pantalla de reportes sí explica el error).
export default function AlertaStockBajo() {
  const { repo } = useAuth();
  const reporte = useCarga(() => repo.reporteStockBajo(), [repo]);
  const { recargar } = reporte;

  useEffect(() => {
    const t = setInterval(recargar, CADA_MS);
    return () => clearInterval(t);
  }, [recargar]);

  if (!reporte.datos) return null;
  const { total, agotadas } = resumenStockBajo(reporte.datos.items);
  if (total === 0) return null;

  const detalle = agotadas > 0 ? `${total} con stock bajo, ${agotadas} agotada(s)` : `${total} con stock bajo`;
  return (
    <Link to="/reportes?tipo=stock-bajo" className={`alerta-stock ${agotadas > 0 ? 'critica' : ''}`} title="Ver el reporte de stock bajo">
      <span aria-hidden="true">⚠</span> {detalle}
    </Link>
  );
}
