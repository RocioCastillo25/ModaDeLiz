// Gestión de usuarios (solo administradora): validación del formulario y filtros de la lista, sin interfaz.
// Las reglas son las de la API (api/src/routes/index.js y services/usuariosService.js); la API vuelve a validar.

export const ROLES = ['empleado', 'gerente', 'administrador'];

export const ROL_TEXTO = { administrador: 'Administradora', gerente: 'Gerente', empleado: 'Empleado' };

export const ROL_AYUDA = {
  empleado: 'Usa solo la app móvil: consulta, vende y pide traspasos para su sucursal.',
  gerente: 'App y web: administra el inventario y los traspasos de su sucursal.',
  administrador: 'Acceso total a todas las sucursales, reportes y usuarios.',
};

export const necesitaSucursal = (rol) => rol === 'gerente' || rol === 'empleado';

export const USUARIO_VACIO = {
  nombre: '', email: '', username: '', password: '', confirmar: '', rol: 'empleado', sucursalId: '',
};

const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const USERNAME = /^[a-zA-Z0-9._-]+$/;

/** Errores por campo ({} si todo está bien). La contraseña y el usuario solo se piden al dar de alta. */
export function validarUsuario(form, esNuevo) {
  const e = {};
  const nombre = form.nombre.trim();
  if (nombre.length < 2) e.nombre = 'Escribe el nombre completo.';
  else if (nombre.length > 120) e.nombre = 'Máximo 120 caracteres.';
  if (!EMAIL.test(form.email.trim())) e.email = 'Escribe un correo válido, por ejemplo ana@modadeliz.mx.';

  if (esNuevo) {
    const u = form.username.trim();
    if (u.length < 3 || u.length > 60) e.username = 'Entre 3 y 60 caracteres.';
    else if (!USERNAME.test(u)) e.username = 'Solo letras sin acentos, números, punto, guion o guion bajo (sin espacios).';
    if (form.password.length < 8) e.password = 'Al menos 8 caracteres.';
    if (form.confirmar !== form.password) e.confirmar = 'Las contraseñas no coinciden.';
  }

  if (!ROLES.includes(form.rol)) e.rol = 'Elige un rol.';
  if (necesitaSucursal(form.rol) && !form.sucursalId) e.sucursalId = 'Gerentes y empleados necesitan una sucursal.';
  return e;
}

/** Cuerpo que espera la API (POST /usuarios o PUT /usuarios/:id). */
export function aCuerpo(form, esNuevo) {
  const cuerpo = { nombre: form.nombre.trim(), email: form.email.trim().toLowerCase(), rol: form.rol };
  if (necesitaSucursal(form.rol)) cuerpo.sucursalId = Number(form.sucursalId);
  if (esNuevo) {
    cuerpo.username = form.username.trim();
    cuerpo.password = form.password;
  }
  return cuerpo;
}

/** Usuario de la API -> campos del formulario de edición. */
export const aFormulario = (u) => ({
  ...USUARIO_VACIO,
  nombre: u.nombre, email: u.email, rol: u.rol,
  sucursalId: u.id_sucursal_asignada ? String(u.id_sucursal_asignada) : '',
});

/** Sugerencia de nombre de usuario a partir del nombre: "Ana López Ruiz" -> "ana.lopez". */
export function sugerirUsername(nombre) {
  const partes = nombre.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase()
    .replace(/[^a-z0-9\s]/g, '').split(/\s+/).filter(Boolean);
  return partes.slice(0, 2).join('.');
}

export const FILTROS_VACIOS = { q: '', rol: '', sucursalId: '', estado: 'activos' };

/** Filtros de la lista: texto (nombre o correo), rol, sucursal y estado (activos, inactivos o todos). */
export function filtrarUsuarios(lista, { q = '', rol = '', sucursalId = '', estado = 'todos' } = {}) {
  const texto = q.trim().toLowerCase();
  return lista
    .filter((u) => !texto || u.nombre.toLowerCase().includes(texto) || u.email.toLowerCase().includes(texto))
    .filter((u) => !rol || u.rol === rol)
    .filter((u) => !sucursalId || u.id_sucursal_asignada === Number(sucursalId))
    .filter((u) => estado === 'todos' || (estado === 'activos' ? u.activo : !u.activo))
    .sort((a, b) => a.nombre.localeCompare(b.nombre, 'es'));
}

/** Mensaje del error de la API para el formulario: { campo, mensaje } o { general }. */
export function errorDeApi(err) {
  if (err.code === 'USUARIO_DUPLICADO' || err.code === 'DUPLICADO') {
    return { campos: { username: 'Ya existe una cuenta con este usuario o correo.', email: 'Ya existe una cuenta con este usuario o correo.' } };
  }
  if (err.code === 'SUCURSAL_REQUERIDA') return { campos: { sucursalId: 'Gerentes y empleados necesitan una sucursal.' } };
  if (err.detalles?.length) {
    return {
      campos: Object.fromEntries(err.detalles.map((d) => [d.campo, 'Valor no válido.'])),
      general: 'Revisa los campos marcados.',
    };
  }
  return { general: err.message };
}
