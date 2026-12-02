import { useState } from 'react';
import { Link, useLocation, useParams } from 'react-router-dom';
import { useAuth } from '../auth/AuthProvider';
import { useCarga } from '../components/useCarga';
import { Cargando, ErrorMensaje, Vacio } from '../components/Estados';
import Existencia from '../components/Existencia';
import Volver from '../components/Volver';
import {
  LIMITE_HISTORIAL, TIPO_MOVIMIENTO, cambio, filtrarMovimientos, resumenHistorial, textoCambio, textoMovimiento,
  tonoMovimiento,
} from './historial';

const fecha = new Intl.DateTimeFormat('es-MX', { dateStyle: 'medium', timeStyle: 'short' });

// Historial de movimientos de una existencia (auditoría): quién cambió cuántas piezas, cuándo y por qué.
// Se llega desde Existencias o desde la ficha de la prenda, que pasan los datos de la fila en el state;
// si se entra directo por la URL, la fila se busca en el inventario.
export default function HistorialPage() {
  const { id } = useParams();
  const { state } = useLocation();
  const { repo } = useAuth();
  const [tipo, setTipo] = useState('');

  const historial = useCarga(() => repo.historialInventario(id), [repo, id]);
  const fila = useCarga(
    () => (state?.fila ? Promise.resolve(state.fila) : repo.listInventario({}).then((l) => l.find((f) => f.id === Number(id)) ?? null)),
    [repo, id],
  );

  const f = fila.datos;
  const movs = historial.datos ?? [];
  const visibles = filtrarMovimientos(movs, tipo);
  const r = resumenHistorial(movs);

  return (
    <section>
      <Volver a="/existencias" texto="Volver a existencias" />
      <div className="encabezado">
        <div>
          <h1>Historial de movimientos</h1>
          {f && (
            <p className="texto-secundario">
              <Link to={`/prendas/${f.id_prenda}`}>{f.descripcion}</Link> · talla {f.talla} · {f.color} · {f.sucursal}
            </p>
          )}
        </div>
        {f && <span className="existencia-actual">Hoy: <Existencia cantidad={f.cantidad} umbral={f.umbral_alerta} /></span>}
      </div>

      {historial.cargando && !historial.datos && <Cargando />}
      {historial.error && <ErrorMensaje mensaje={historial.error} onReintentar={historial.recargar} />}
      {historial.datos && movs.length === 0 && <Vacio texto="Esta existencia todavía no tiene movimientos." />}

      {movs.length > 0 && (
        <>
          <div className="resumen">
            <div className="tarjeta cifra"><span className="cifra-valor">{r.movimientos}</span><span className="cifra-etiqueta">Movimientos</span></div>
            <div className="tarjeta cifra"><span className="cifra-valor">+{r.entradas}</span><span className="cifra-etiqueta">Piezas que entraron</span></div>
            <div className="tarjeta cifra"><span className="cifra-valor">−{r.salidas}</span><span className="cifra-etiqueta">Piezas que salieron</span></div>
            <div className="tarjeta cifra"><span className="cifra-valor">{r.vendidas}</span><span className="cifra-etiqueta">Vendidas</span></div>
          </div>

          <div className="tarjeta filtros">
            <label className="campo">
              <span>Tipo de movimiento</span>
              <select value={tipo} onChange={(e) => setTipo(e.target.value)}>
                <option value="">Todos</option>
                {Object.entries(TIPO_MOVIMIENTO).map(([clave, t]) => <option key={clave} value={clave}>{t.texto}</option>)}
              </select>
            </label>
            {tipo && <p className="texto-secundario ayuda-filtro">{TIPO_MOVIMIENTO[tipo].ayuda}.</p>}
          </div>

          {visibles.length === 0 ? (
            <Vacio texto="No hay movimientos de este tipo." />
          ) : (
            <div className="tabla-contenedor tarjeta">
              <table>
                <thead>
                  <tr><th>Fecha</th><th>Movimiento</th><th className="num">Cambio</th><th className="num">Antes → después</th><th>Hecho por</th></tr>
                </thead>
                <tbody>
                  {visibles.map((m) => (
                    <tr key={m.id}>
                      <td>{fecha.format(new Date(m.timestamp))}</td>
                      <td><span className={`badge ${tonoMovimiento(m.tipo_movimiento)}`} title={TIPO_MOVIMIENTO[m.tipo_movimiento]?.ayuda}>{textoMovimiento(m.tipo_movimiento)}</span></td>
                      <td className={`num cambio ${cambio(m) > 0 ? 'sube' : cambio(m) < 0 ? 'baja' : ''}`}>{textoCambio(m)}</td>
                      <td className="num">{m.cantidad_anterior} → <strong>{m.cantidad_nueva}</strong></td>
                      <td>{m.usuario ?? <span className="texto-secundario">—</span>}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
              <p className="pie">
                {visibles.length} movimiento(s)
                {movs.length >= LIMITE_HISTORIAL && ` · se muestran los ${LIMITE_HISTORIAL} más recientes`}
              </p>
            </div>
          )}
        </>
      )}
    </section>
  );
}
