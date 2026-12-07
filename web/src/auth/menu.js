// Menú lateral de la web según el rol, agrupado por secciones. Para agregar una pantalla nueva
// basta con sumar una línea aquí (con su grupo y los roles que pueden verla) y su <Route> en App.jsx.
// Los empleados no usan la web (App.jsx les muestra "Usa la app móvil").
// `contador` indica que el enlace muestra un número de pendientes (lo calcula Layout).
export const ENLACES = [
  { to: '/', texto: 'Inicio', grupo: 'General', roles: ['administrador', 'gerente'], end: true },
  { to: '/catalogo', texto: 'Catálogo', grupo: 'Inventario', roles: ['administrador', 'gerente'] },
  { to: '/existencias', texto: 'Existencias', grupo: 'Inventario', roles: ['administrador', 'gerente'] },
  { to: '/carga', texto: 'Cargar o ajustar', grupo: 'Inventario', roles: ['administrador', 'gerente'] },
  { to: '/traspasos', texto: 'Traspasos', grupo: 'Operación', roles: ['administrador', 'gerente'], contador: 'traspasos' },
  { to: '/reportes', texto: 'Reportes', grupo: 'Operación', roles: ['administrador', 'gerente'] },
  { to: '/usuarios', texto: 'Usuarios', grupo: 'Administración', roles: ['administrador'] },
];

export const enlacesPara = (rol) => ENLACES.filter((e) => e.roles.includes(rol));

/** Los enlaces del rol agrupados en el orden en que aparecen: [{ grupo, enlaces }]. */
export function gruposPara(rol) {
  const grupos = [];
  for (const e of enlacesPara(rol)) {
    let g = grupos.find((x) => x.grupo === e.grupo);
    if (!g) grupos.push((g = { grupo: e.grupo, enlaces: [] }));
    g.enlaces.push(e);
  }
  return grupos;
}
