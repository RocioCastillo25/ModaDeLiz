import { useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { useAuth } from '../auth/AuthProvider';
import { useCarga } from '../components/useCarga';
import { Cargando, ErrorMensaje, Vacio } from '../components/Estados';
import Aviso from '../components/Aviso';
import { FILTROS_VACIOS, ROLES, ROL_TEXTO, filtrarUsuarios } from './usuarios';

const fecha = new Intl.DateTimeFormat('es-MX', { dateStyle: 'medium' });

// Gestión de usuarios (solo administradora): lista con filtros, alta, edición y activar/desactivar.
// Los filtros viven en la URL, así se conservan al volver del formulario.
export default function UsuariosPage() {
  const { repo, usuario: yo } = useAuth();
  const [params, setParams] = useSearchParams();
  const filtros = Object.fromEntries(Object.entries(FILTROS_VACIOS).map(([k, v]) => [k, params.get(k) ?? v]));

  const sucursales = useCarga(() => repo.listSucursales(), [repo]);
  const lista = useCarga(() => repo.listUsuarios({}), [repo]);

  const [porDesactivar, setPorDesactivar] = useState(null);
  const [trabajando, setTrabajando] = useState(null);
  const [mensaje, setMensaje] = useState(null); // { tipo: 'exito' | 'falla', texto }

  const cambiar = (campo) => (e) => {
    const p = new URLSearchParams(params);
    const valor = e.target.value;
    if (valor === FILTROS_VACIOS[campo]) p.delete(campo); else p.set(campo, valor);
    setParams(p, { replace: true });
  };
  const hayFiltros = Object.entries(filtros).some(([k, v]) => v !== FILTROS_VACIOS[k]);
  const nombreSucursal = (id) => sucursales.datos?.find((s) => s.id === id)?.nombre ?? '—';

  async function cambiarActivo(u, activo) {
    setPorDesactivar(null);
    setMensaje(null);
    setTrabajando(u.id);
    try {
      await repo.cambiarActivoUsuario(u.id, activo);
      setMensaje({
        tipo: 'exito',
        texto: activo
          ? `${u.nombre} puede volver a iniciar sesión.`
          : `${u.nombre} ya no puede iniciar sesión. Su historial se conserva.`,
      });
      lista.recargar();
    } catch (err) {
      setMensaje({ tipo: 'falla', texto: err.message });
    } finally {
      setTrabajando(null);
    }
  }

  const todos = lista.datos || [];
  const visibles = filtrarUsuarios(todos, filtros);
  const activos = todos.filter((u) => u.activo);
  const porRol = (rol) => activos.filter((u) => u.rol === rol).length;

  return (
    <section>
      <div className="encabezado">
        <h1>Usuarios</h1>
        <Link to="/usuarios/nuevo" className="btn">+ Nuevo usuario</Link>
      </div>
      <Aviso />

      {lista.datos && (
        <div className="resumen">
          <div className="tarjeta cifra"><span className="cifra-valor">{activos.length}</span><span className="cifra-etiqueta">Cuentas activas</span></div>
          <div className="tarjeta cifra"><span className="cifra-valor">{porRol('empleado')}</span><span className="cifra-etiqueta">Empleados</span></div>
          <div className="tarjeta cifra"><span className="cifra-valor">{porRol('gerente')}</span><span className="cifra-etiqueta">Gerentes</span></div>
          <div className="tarjeta cifra"><span className="cifra-valor">{todos.length - activos.length}</span><span className="cifra-etiqueta">Desactivadas</span></div>
        </div>
      )}

      <div className="tarjeta filtros" role="search">
        <label className="campo ancho">
          <span>Buscar</span>
          <input type="search" placeholder="Nombre o correo…" value={filtros.q} onChange={cambiar('q')} />
        </label>
        <label className="campo">
          <span>Rol</span>
          <select value={filtros.rol} onChange={cambiar('rol')}>
            <option value="">Todos</option>
            {ROLES.map((r) => <option key={r} value={r}>{ROL_TEXTO[r]}</option>)}
          </select>
        </label>
        <label className="campo">
          <span>Sucursal</span>
          <select value={filtros.sucursalId} onChange={cambiar('sucursalId')}>
            <option value="">Todas</option>
            {sucursales.datos?.map((s) => <option key={s.id} value={s.id}>{s.nombre}</option>)}
          </select>
        </label>
        <label className="campo">
          <span>Estado</span>
          <select value={filtros.estado} onChange={cambiar('estado')}>
            <option value="activos">Activas</option>
            <option value="inactivos">Desactivadas</option>
            <option value="todos">Todas</option>
          </select>
        </label>
        {hayFiltros && <button className="btn secundario" onClick={() => setParams({}, { replace: true })}>Limpiar</button>}
      </div>

      {mensaje && <p className={`mensaje ${mensaje.tipo}`} role={mensaje.tipo === 'falla' ? 'alert' : 'status'}>{mensaje.texto}</p>}

      {lista.cargando && !lista.datos && <Cargando />}
      {lista.error && <ErrorMensaje mensaje={lista.error} onReintentar={lista.recargar} />}
      {lista.datos && visibles.length === 0 && <Vacio texto="No hay usuarios con estos filtros." />}
      {lista.datos && visibles.length > 0 && (
        <div className="tabla-contenedor tarjeta">
          <table className="tabla-usuarios">
            <thead>
              <tr><th>Persona</th><th>Rol</th><th>Sucursal</th><th>Estado</th><th className="col-alta">Alta</th><th><span className="oculto-visual">Acciones</span></th></tr>
            </thead>
            <tbody>
              {visibles.map((u) => {
                const soyYo = u.id === yo.id;
                const ocupado = trabajando === u.id;
                return (
                  <tr key={u.id} className={u.activo ? '' : 'fila-inactiva'}>
                    <td className="celda-persona">
                      <strong>{u.nombre}</strong>{soyYo && <span className="etiqueta-yo">Tú</span>}
                      <span className="correo">{u.email}</span>
                    </td>
                    <td><span className={`rol rol-${u.rol}`}>{ROL_TEXTO[u.rol]}</span></td>
                    <td>{u.id_sucursal_asignada ? nombreSucursal(u.id_sucursal_asignada) : 'Todas'}</td>
                    <td>{u.activo ? <span className="badge ok">Activa</span> : <span className="badge agotado">Desactivada</span>}</td>
                    <td className="texto-secundario col-alta">{fecha.format(new Date(u.creado_en))}</td>
                    <td className="celda-acciones">
                      {porDesactivar === u.id ? (
                        <span className="acciones">
                          <span>¿Desactivar?</span>
                          <button className="btn peligro" onClick={() => cambiarActivo(u, false)}>Sí</button>
                          <button className="btn secundario" onClick={() => setPorDesactivar(null)}>No</button>
                        </span>
                      ) : (
                        <span className="acciones">
                          <Link to={`/usuarios/${u.id}/editar`} className="btn secundario">Editar</Link>
                          {u.activo && !soyYo && (
                            <button className="btn peligro" onClick={() => setPorDesactivar(u.id)} disabled={ocupado}>Desactivar</button>
                          )}
                          {!u.activo && (
                            <button className="btn secundario" onClick={() => cambiarActivo(u, true)} disabled={ocupado}>
                              {ocupado ? 'Activando…' : 'Activar'}
                            </button>
                          )}
                        </span>
                      )}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
          <p className="pie">{visibles.length} de {todos.length} cuenta(s)</p>
        </div>
      )}
    </section>
  );
}
