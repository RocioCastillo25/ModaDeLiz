import { useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { useAuth } from '../auth/AuthProvider';
import { useCarga } from '../components/useCarga';
import { Cargando, ErrorMensaje, Vacio } from '../components/Estados';
import Existencia from '../components/Existencia';
import DescargaReporte from '../components/DescargaReporte';
import { periodoTexto, reportesPara, resumenStockBajo, validarPeriodo } from './reportes';

// Selector de sucursal: la administradora elige o ve todas; el gerente tiene la suya fija (la API lo fuerza).
function FiltroSucursal({ valor, onCambio }) {
  const { repo, usuario } = useAuth();
  const esAdmin = usuario.rol === 'administrador';
  const sucursales = useCarga(() => repo.listSucursales(), [repo]);
  return (
    <label className="campo">
      <span>Sucursal</span>
      <select value={esAdmin ? valor : String(usuario.sucursalId)} onChange={(e) => onCambio(e.target.value)} disabled={!esAdmin}>
        {esAdmin && <option value="">Todas</option>}
        {sucursales.datos?.map((s) => <option key={s.id} value={s.id}>{s.nombre}</option>)}
      </select>
    </label>
  );
}

// Los tres estados de toda consulta; si hay datos, pinta lo que reciba como función.
function Consulta({ carga, vacio, hayDatos, children }) {
  if (carga.cargando && !carga.datos) return <Cargando />;
  if (carga.error) return <ErrorMensaje mensaje={carga.error} onReintentar={carga.recargar} />;
  if (!hayDatos) return <Vacio texto={vacio} />;
  return children;
}

function ReporteExistencias() {
  const { repo, usuario } = useAuth();
  const [sucursalId, setSucursalId] = useState(usuario.rol === 'administrador' ? '' : String(usuario.sucursalId));
  const reporte = useCarga(() => repo.reporteExistencias({ sucursalId }), [repo, sucursalId]);
  const filtros = { sucursalId };

  return (
    <>
      <div className="tarjeta filtros">
        <FiltroSucursal valor={sucursalId} onCambio={setSucursalId} />
        <DescargaReporte clave="existencias" filtros={filtros} deshabilitado={!reporte.datos} />
      </div>
      <Consulta carga={reporte} hayDatos={reporte.datos?.sucursales.length > 0} vacio="No hay sucursales para reportar.">
        {reporte.datos?.sucursales.map((s) => (
          <details key={s.id_sucursal} className="tarjeta sucursal-reporte" open={reporte.datos.sucursales.length === 1}>
            <summary>
              <strong>{s.sucursal}</strong>
              <span>{s.productos_distintos} producto(s) distinto(s) · {s.piezas} pieza(s)</span>
            </summary>
            {s.detalle.length === 0 ? <p className="texto-secundario">Sin piezas con existencia.</p> : (
              <div className="tabla-contenedor">
                <table>
                  <thead><tr><th>Prenda</th><th>Talla</th><th>Color</th><th className="num">Piezas</th></tr></thead>
                  <tbody>
                    {s.detalle.map((d, i) => (
                      <tr key={`${d.id_prenda}-${d.talla}-${d.color}-${i}`}>
                        <td><Link to={`/prendas/${d.id_prenda}`}>{d.descripcion}</Link></td>
                        <td>{d.talla}</td><td>{d.color}</td><td className="num">{d.cantidad}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </details>
        ))}
      </Consulta>
    </>
  );
}

const LIMITES = [5, 10, 20, 50];

function ReporteMasVendidos() {
  const { repo } = useAuth();
  const [sucursalId, setSucursalId] = useState('');
  const [desde, setDesde] = useState('');
  const [hasta, setHasta] = useState('');
  const [limite, setLimite] = useState('10');

  const errorPeriodo = validarPeriodo({ desde, hasta });
  // Con el periodo al revés no se consulta: se avisa en pantalla en vez de esperar el 400 de la API
  const reporte = useCarga(
    () => (errorPeriodo ? Promise.resolve(null) : repo.reporteMasVendidos({ sucursalId, desde, hasta, limite })),
    [repo, sucursalId, desde, hasta, limite, errorPeriodo]
  );
  const filtros = { sucursalId, desde, hasta, limite };

  return (
    <>
      <div className="tarjeta filtros">
        <FiltroSucursal valor={sucursalId} onCambio={setSucursalId} />
        <label className="campo">
          <span>Desde</span>
          <input type="date" value={desde} max={hasta || undefined} onChange={(e) => setDesde(e.target.value)} aria-invalid={Boolean(errorPeriodo)} />
        </label>
        <label className="campo">
          <span>Hasta</span>
          <input type="date" value={hasta} min={desde || undefined} onChange={(e) => setHasta(e.target.value)} aria-invalid={Boolean(errorPeriodo)} />
        </label>
        <label className="campo">
          <span>Cuántas prendas</span>
          <select value={limite} onChange={(e) => setLimite(e.target.value)}>
            {LIMITES.map((n) => <option key={n} value={n}>{n}</option>)}
          </select>
        </label>
        <DescargaReporte clave="mas-vendidos" filtros={filtros} deshabilitado={Boolean(errorPeriodo) || !reporte.datos} />
      </div>

      {errorPeriodo && <p className="mensaje falla" role="alert">{errorPeriodo}</p>}
      {!errorPeriodo && (
        <Consulta carga={reporte} hayDatos={reporte.datos?.items.length > 0} vacio="No hubo ventas en este periodo.">
          <div className="tabla-contenedor tarjeta">
            <table>
              <thead><tr><th className="num">#</th><th>Prenda</th><th className="num">Piezas vendidas</th></tr></thead>
              <tbody>
                {reporte.datos?.items.map((it, i) => (
                  <tr key={it.id_prenda}>
                    <td className="num">{i + 1}</td>
                    <td><Link to={`/prendas/${it.id_prenda}`}>{it.descripcion}</Link></td>
                    <td className="num">{it.piezas_vendidas}</td>
                  </tr>
                ))}
              </tbody>
            </table>
            <p className="pie">{sucursalId ? reporte.datos?.items[0]?.sucursal : 'Todas las sucursales'} · {periodoTexto({ desde, hasta })}</p>
          </div>
        </Consulta>
      )}
    </>
  );
}

function ReporteStockBajo() {
  const { repo, usuario } = useAuth();
  const [sucursalId, setSucursalId] = useState(usuario.rol === 'administrador' ? '' : String(usuario.sucursalId));
  const reporte = useCarga(() => repo.reporteStockBajo({ sucursalId }), [repo, sucursalId]);
  const resumen = resumenStockBajo(reporte.datos?.items);

  return (
    <>
      <div className="tarjeta filtros">
        <FiltroSucursal valor={sucursalId} onCambio={setSucursalId} />
        <DescargaReporte clave="stock-bajo" filtros={{ sucursalId }} deshabilitado={!reporte.datos} />
      </div>
      {reporte.datos && (
        <div className="resumen resumen-3">
          <div className="tarjeta cifra bajo"><span className="cifra-valor">{resumen.bajas}</span><span className="cifra-etiqueta">Con stock bajo</span></div>
          <div className="tarjeta cifra agotado"><span className="cifra-valor">{resumen.agotadas}</span><span className="cifra-etiqueta">Agotadas</span></div>
          <div className="tarjeta cifra"><span className="cifra-valor">{resumen.total}</span><span className="cifra-etiqueta">Registros en total</span></div>
        </div>
      )}
      <Consulta carga={reporte} hayDatos={reporte.datos?.items.length > 0} vacio="Todo en orden: ninguna prenda está en o por debajo de su umbral.">
        <div className="tabla-contenedor tarjeta">
          <table>
            <thead><tr><th>Prenda</th><th>Sucursal</th><th>Talla</th><th>Color</th><th className="num">Piezas</th><th className="num">Umbral</th></tr></thead>
            <tbody>
              {reporte.datos?.items.map((it) => (
                <tr key={it.id}>
                  <td><Link to={`/prendas/${it.id_prenda}`}>{it.descripcion}</Link></td>
                  <td>{it.sucursal}</td><td>{it.talla}</td><td>{it.color}</td>
                  <td className="num"><Existencia cantidad={it.cantidad} umbral={it.umbral_alerta} /></td>
                  <td className="num">{it.umbral_alerta}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Consulta>
    </>
  );
}

const VISTAS = { existencias: ReporteExistencias, 'mas-vendidos': ReporteMasVendidos, 'stock-bajo': ReporteStockBajo };

// Reportes de la tienda. La pestaña va en la dirección (?tipo=stock-bajo) para poder enlazarla desde el aviso de la barra.
export default function ReportesPage() {
  const { usuario } = useAuth();
  const disponibles = reportesPara(usuario.rol);
  const [params, setParams] = useSearchParams();
  const actual = disponibles.find((r) => r.clave === params.get('tipo')) ?? disponibles[0];
  const Vista = VISTAS[actual.clave];

  return (
    <section>
      <div className="encabezado"><h1>Reportes</h1></div>
      <div className="pestanas" role="tablist" aria-label="Tipo de reporte">
        {disponibles.map((r) => (
          <button key={r.clave} type="button" role="tab" aria-selected={r.clave === actual.clave}
            className={r.clave === actual.clave ? 'activa' : ''} onClick={() => setParams({ tipo: r.clave })}>
            {r.texto}
          </button>
        ))}
      </div>
      <Vista key={actual.clave} />
    </section>
  );
}
