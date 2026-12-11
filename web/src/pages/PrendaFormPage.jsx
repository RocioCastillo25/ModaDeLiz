import { useEffect, useState } from 'react';
import { Link, useLocation, useNavigate, useParams } from 'react-router-dom';
import { useRepo } from '../auth/AuthProvider';
import { Cargando, ErrorMensaje } from '../components/Estados';
import { TIPOS_FOTO, urlFoto, validarFoto } from '../api/fotos';
import { PRENDA_VACIA, aCuerpo, aFormulario, validarPrenda } from './prendaValidacion';
import { TEMPORADAS } from './temporadas';

// Alta (/prendas/nueva) y edición (/prendas/:id/editar) de prendas en un solo formulario.
export default function PrendaFormPage() {
  const { id } = useParams();
  const esNueva = !id;
  const repo = useRepo();
  const navigate = useNavigate();

  const [form, setForm] = useState(PRENDA_VACIA);
  const [errores, setErrores] = useState({});
  const [carga, setCarga] = useState({ cargando: !esNueva, error: null });
  const [enviando, setEnviando] = useState(false);
  // Si al dar de alta la prenda se guardó pero la foto falló, se llega aquí (edición) con ese aviso.
  const location = useLocation();
  const [errorEnvio, setErrorEnvio] = useState(location.state?.errorFoto ?? null);
  // Al regresar a la ficha, su "Volver" sigue llevando a donde estaba (catálogo o existencias con sus filtros)
  const volverFicha = { volver: location.state?.volver ?? { a: '/catalogo', texto: 'Volver al catálogo' } };
  const [confirmarBaja, setConfirmarBaja] = useState(false);
  const [archivo, setArchivo] = useState(null);       // imagen elegida, aún sin subir
  const [previaLocal, setPreviaLocal] = useState(null);
  const [errorFoto, setErrorFoto] = useState(null);

  // Libera la URL temporal de la vista previa al cambiar de imagen o salir del formulario
  useEffect(() => () => { if (previaLocal) URL.revokeObjectURL(previaLocal); }, [previaLocal]);

  const vistaPrevia = previaLocal || urlFoto(form.foto_url);

  function elegirFoto(e) {
    const elegido = e.target.files?.[0];
    e.target.value = '';   // permite volver a elegir el mismo archivo
    if (!elegido) return;
    const problema = validarFoto(elegido);
    setErrorFoto(problema);
    if (problema) return;
    setArchivo(elegido);
    setPreviaLocal(URL.createObjectURL(elegido));
  }

  function quitarFoto() {
    setArchivo(null);
    setPreviaLocal(null);
    setErrorFoto(null);
  }

  useEffect(() => {
    if (esNueva) return;
    repo.getPrenda(id)
      .then((p) => { setForm(aFormulario(p)); setCarga({ cargando: false, error: null }); })
      .catch((e) => setCarga({ cargando: false, error: e.message }));
  }, [repo, id, esNueva]);

  const cambiar = (campo) => (e) => {
    setForm((f) => ({ ...f, [campo]: e.target.value }));
    setErrores((er) => ({ ...er, [campo]: undefined }));
  };

  async function guardar(e) {
    e.preventDefault();
    setErrorEnvio(null);
    const v = validarPrenda(form, esNueva);
    setErrores(v);
    if (Object.keys(v).length) return;

    setEnviando(true);
    try {
      const cuerpo = aCuerpo(form, esNueva);
      const prenda = esNueva ? await repo.crearPrenda(cuerpo) : await repo.actualizarPrenda(id, cuerpo);
      if (archivo) {
        try {
          await repo.subirFoto(prenda.id, archivo);
        } catch (err) {
          // Los datos ya quedaron guardados: solo falta la foto. Al dar de alta se pasa a edición
          // para no volver a crear la prenda al reintentar.
          const mensaje = `Los datos se guardaron, pero la foto no se pudo subir: ${err.message}`;
          setErrorEnvio(mensaje);
          if (esNueva) navigate(`/prendas/${prenda.id}/editar`, { replace: true, state: { errorFoto: mensaje } });
          return;
        }
      }
      navigate(`/prendas/${prenda.id}`, {
        replace: !esNueva,
        state: {
          aviso: esNueva ? 'Prenda dada de alta.' : 'Cambios guardados.',
          volver: volverFicha.volver,
        },
      });
    } catch (err) {
      if (err.code === 'CODIGO_DUPLICADO' || err.code === 'DUPLICADO') {
        setErrores({ codigo_barras: 'Ya existe una prenda con este código de barras.' });
      } else if (err.detalles?.length) {
        setErrores(Object.fromEntries(err.detalles.map((d) => [d.campo, 'Valor no válido.'])));
        setErrorEnvio('Revisa los campos marcados.');
      } else {
        setErrorEnvio(err.message);
      }
    } finally {
      setEnviando(false);
    }
  }

  async function desactivar() {
    setEnviando(true);
    try {
      await repo.desactivarPrenda(id);
      navigate('/catalogo', { state: { aviso: 'La prenda se desactivó y ya no aparece en el catálogo.' } });
    } catch (err) {
      setErrorEnvio(err.message);
      setEnviando(false);
    }
  }

  if (carga.cargando) return <Cargando />;
  if (carga.error) return <ErrorMensaje mensaje={carga.error} />;

  const campo = (nombre, etiqueta, props = {}) => (
    <label className="campo">
      <span>{etiqueta}</span>
      <input value={form[nombre]} onChange={cambiar(nombre)} aria-invalid={!!errores[nombre]} {...props} />
      {errores[nombre] && <span className="error-campo">{errores[nombre]}</span>}
    </label>
  );

  return (
    <section className="formulario-pagina">
      <Link to={esNueva ? '/catalogo' : `/prendas/${id}`} state={volverFicha} className="volver">← {esNueva ? 'Volver al catálogo' : 'Volver a la ficha'}</Link>
      <div className="encabezado"><h1>{esNueva ? 'Nueva prenda' : 'Editar prenda'}</h1></div>

      {errorEnvio && <p className="mensaje falla" role="alert">{errorEnvio}</p>}

      <form className="tarjeta formulario" onSubmit={guardar} noValidate>
        {campo('codigo_barras', 'Código de barras *', {
          disabled: !esNueva, autoFocus: esNueva, inputMode: 'numeric', placeholder: '7501000000011',
        })}
        {!esNueva && <p className="ayuda-form">El código de barras no se puede cambiar después del alta.</p>}
        {campo('descripcion', 'Descripción *', { placeholder: 'Blusa manga corta lisa', autoFocus: !esNueva })}
        <div className="fila">
          {campo('marca', 'Marca', { placeholder: 'Lizz' })}
          {campo('categoria', 'Categoría', { placeholder: 'Blusas', list: 'categorias' })}
        </div>
        <datalist id="categorias">
          {['Blusas', 'Pantalones', 'Vestidos', 'Suéteres', 'Faldas', 'Chamarras'].map((c) => <option key={c} value={c} />)}
        </datalist>
        <div className="fila">
          <label className="campo">
            <span>Temporada</span>
            <select value={form.temporada} onChange={cambiar('temporada')}>
              <option value="">Sin temporada</option>
              {TEMPORADAS.map((t) => <option key={t.valor} value={t.valor}>{t.texto}</option>)}
              {form.temporada && !TEMPORADAS.some((t) => t.valor === form.temporada) && <option value={form.temporada}>{form.temporada}</option>}
            </select>
          </label>
          {campo('umbral_alerta', 'Alerta de stock bajo (piezas)', { type: 'number', min: 0, step: 1 })}
        </div>
        <div className="campo">
          <span>Foto</span>
          <div className="subir-foto">
            {vistaPrevia
              ? <img src={vistaPrevia} alt="Vista previa de la foto" className="vista-previa" />
              : <div className="vista-previa sin-foto">Sin foto</div>}
            <div className="subir-foto-acciones">
              <label className={`btn secundario${enviando ? ' deshabilitado' : ''}`}>
                {vistaPrevia ? 'Cambiar imagen' : 'Subir imagen'}
                <input type="file" accept={TIPOS_FOTO.join(',')} onChange={elegirFoto} disabled={enviando} className="oculto-visual" />
              </label>
              {archivo && <button type="button" className="btn-texto" onClick={quitarFoto} disabled={enviando}>Quitar</button>}
              <span className="ayuda">{archivo ? archivo.name : 'JPG, PNG o WebP de hasta 5 MB.'}</span>
              {errorFoto && <span className="error-campo" role="alert">{errorFoto}</span>}
            </div>
          </div>
        </div>

        <div className="acciones">
          <button className="btn" type="submit" disabled={enviando}>
            {enviando ? 'Guardando…' : esNueva ? 'Dar de alta' : 'Guardar cambios'}
          </button>
          <Link to={esNueva ? '/catalogo' : `/prendas/${id}`} state={volverFicha} className="btn secundario">Cancelar</Link>
        </div>
      </form>

      {!esNueva && (
        <div className="tarjeta zona-baja">
          <h3>Desactivar prenda</h3>
          <p className="texto-secundario">Deja de aparecer en el catálogo y en la app. Su historial de inventario se conserva.</p>
          {!confirmarBaja ? (
            <button className="btn peligro" onClick={() => setConfirmarBaja(true)} disabled={enviando}>Desactivar</button>
          ) : (
            <div className="acciones">
              <span>¿Seguro que quieres desactivarla?</span>
              <button className="btn peligro" onClick={desactivar} disabled={enviando}>Sí, desactivar</button>
              <button className="btn secundario" onClick={() => setConfirmarBaja(false)} disabled={enviando}>No</button>
            </div>
          )}
        </div>
      )}
    </section>
  );
}
