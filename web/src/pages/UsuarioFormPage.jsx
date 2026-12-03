import { useEffect, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { useAuth } from '../auth/AuthProvider';
import { useCarga } from '../components/useCarga';
import { Cargando, ErrorMensaje } from '../components/Estados';
import {
  ROLES, ROL_AYUDA, ROL_TEXTO, USUARIO_VACIO, aCuerpo, aFormulario, errorDeApi, necesitaSucursal,
  sugerirUsername, validarUsuario,
} from './usuarios';

// Alta (/usuarios/nuevo) y edición (/usuarios/:id/editar) de cuentas. El alta crea la cuenta en Keycloak
// con la contraseña que se captura aquí; el usuario y la contraseña no se cambian desde la edición.
export default function UsuarioFormPage() {
  const { id } = useParams();
  const esNuevo = !id;
  const { repo, usuario: yo } = useAuth();
  const navigate = useNavigate();
  const sucursales = useCarga(() => repo.listSucursales(), [repo]);

  const [form, setForm] = useState(USUARIO_VACIO);
  const [original, setOriginal] = useState(null);
  const [carga, setCarga] = useState({ cargando: !esNuevo, error: null });
  const [errores, setErrores] = useState({});
  const [errorEnvio, setErrorEnvio] = useState(null);
  const [enviando, setEnviando] = useState(false);
  const [verPassword, setVerPassword] = useState(false);
  const [usernameTocado, setUsernameTocado] = useState(false);

  useEffect(() => {
    if (esNuevo) return;
    repo.getUsuario(id)
      .then((u) => { setForm(aFormulario(u)); setOriginal(u); setCarga({ cargando: false, error: null }); })
      .catch((e) => setCarga({ cargando: false, error: e.message }));
  }, [repo, id, esNuevo]);

  const poner = (campo, valor) => {
    // Mientras no lo escriba a mano, el usuario se sugiere a partir del nombre
    const sugerir = campo === 'nombre' && esNuevo && !usernameTocado;
    setForm((f) => ({ ...f, [campo]: valor, ...(sugerir ? { username: sugerirUsername(valor) } : {}) }));
    setErrores((e) => ({ ...e, [campo]: undefined, ...(sugerir ? { username: undefined } : {}) }));
  };
  const cambiar = (campo) => (e) => {
    if (campo === 'username') setUsernameTocado(true);
    poner(campo, e.target.value);
  };

  async function guardar(e) {
    e.preventDefault();
    setErrorEnvio(null);
    const v = validarUsuario(form, esNuevo);
    setErrores(v);
    if (Object.keys(v).length) return;

    setEnviando(true);
    try {
      const cuerpo = aCuerpo(form, esNuevo);
      if (esNuevo) await repo.crearUsuario(cuerpo);
      else await repo.actualizarUsuario(id, cuerpo);
      navigate('/usuarios', {
        state: {
          aviso: esNuevo
            ? `Se creó la cuenta de ${cuerpo.nombre}. Ya puede iniciar sesión con el usuario "${cuerpo.username}".`
            : `Se guardaron los cambios de ${cuerpo.nombre}.`,
        },
      });
    } catch (err) {
      const r = errorDeApi(err);
      if (r.campos) setErrores(r.campos);
      setErrorEnvio(r.general ?? null);
    } finally {
      setEnviando(false);
    }
  }

  if (carga.cargando) return <Cargando />;
  if (carga.error) return <ErrorMensaje mensaje={carga.error} />;

  const soyYo = !esNuevo && Number(id) === yo.id;
  const campo = (nombre, etiqueta, props = {}, ayuda = null) => (
    <label className="campo">
      <span>{etiqueta}</span>
      <input value={form[nombre]} onChange={cambiar(nombre)} aria-invalid={!!errores[nombre]} disabled={enviando} {...props} />
      {errores[nombre] ? <span className="error-campo">{errores[nombre]}</span> : ayuda && <span className="ayuda">{ayuda}</span>}
    </label>
  );

  return (
    <section className="formulario-pagina">
      <Link to="/usuarios" className="volver">← Volver a usuarios</Link>
      <div className="encabezado">
        <h1>{esNuevo ? 'Nuevo usuario' : `Editar a ${original?.nombre}`}</h1>
      </div>

      {errorEnvio && <p className="mensaje falla" role="alert">{errorEnvio}</p>}

      <form className="tarjeta formulario" onSubmit={guardar} noValidate>
        <fieldset className="grupo-form" disabled={enviando}>
          <legend>Datos de la persona</legend>
          {campo('nombre', 'Nombre completo *', { autoFocus: true, autoComplete: 'off', placeholder: 'Ana López Ruiz' })}
          {campo('email', 'Correo *', { type: 'email', autoComplete: 'off', placeholder: 'ana.lopez@modadeliz.mx' })}
        </fieldset>

        <fieldset className="grupo-form" disabled={enviando || soyYo}>
          <legend>Rol y sucursal</legend>
          {soyYo && <p className="ayuda-form">No puedes cambiar tu propio rol ni tu sucursal.</p>}
          <div className="opciones-rol" role="radiogroup" aria-label="Rol">
            {ROLES.map((r) => (
              <label key={r} className={`opcion-rol${form.rol === r ? ' elegida' : ''}`}>
                <input type="radio" name="rol" value={r} checked={form.rol === r} onChange={() => poner('rol', r)} />
                <span>
                  <strong>{ROL_TEXTO[r]}</strong>
                  <span className="texto-secundario">{ROL_AYUDA[r]}</span>
                </span>
              </label>
            ))}
          </div>
          {errores.rol && <span className="error-campo">{errores.rol}</span>}

          {necesitaSucursal(form.rol) ? (
            <label className="campo">
              <span>Sucursal *</span>
              <select value={form.sucursalId} onChange={cambiar('sucursalId')} aria-invalid={!!errores.sucursalId}>
                <option value="">Elegir…</option>
                {sucursales.datos?.map((s) => <option key={s.id} value={s.id}>{s.nombre}</option>)}
              </select>
              {errores.sucursalId && <span className="error-campo">{errores.sucursalId}</span>}
            </label>
          ) : (
            <p className="ayuda-form">La administradora trabaja con todas las sucursales.</p>
          )}
        </fieldset>

        {esNuevo ? (
          <fieldset className="grupo-form" disabled={enviando}>
            <legend>Acceso</legend>
            {campo('username', 'Usuario para iniciar sesión *', { autoComplete: 'off', placeholder: 'ana.lopez' },
              'Se sugiere a partir del nombre. No se puede cambiar después.')}
            <div className="fila">
              {campo('password', 'Contraseña *', { type: verPassword ? 'text' : 'password', autoComplete: 'new-password' }, 'Al menos 8 caracteres.')}
              {campo('confirmar', 'Repite la contraseña *', { type: verPassword ? 'text' : 'password', autoComplete: 'new-password' })}
            </div>
            <label className="check">
              <input type="checkbox" checked={verPassword} onChange={(e) => setVerPassword(e.target.checked)} />
              Mostrar contraseña
            </label>
            <p className="ayuda-form">Entrégale el usuario y la contraseña a la persona en privado.</p>
          </fieldset>
        ) : (
          <p className="ayuda-form">El usuario y la contraseña se administran en Keycloak; aquí solo se editan los datos, el rol y la sucursal.</p>
        )}

        <div className="acciones">
          <button className="btn" type="submit" disabled={enviando}>
            {enviando ? 'Guardando…' : esNuevo ? 'Crear cuenta' : 'Guardar cambios'}
          </button>
          <Link to="/usuarios" className="btn secundario">Cancelar</Link>
        </div>
      </form>
    </section>
  );
}
