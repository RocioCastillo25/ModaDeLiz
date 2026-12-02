// Menú de la web según el rol. Para agregar una pantalla nueva basta con sumar una línea
// aquí (con los roles que pueden verla) y su <Route> en App.jsx.
// Los empleados no usan la web (App.jsx les muestra "Usa la app móvil").
export const ENLACES = [
  { to: '/', texto: 'Catálogo', roles: ['administrador', 'gerente'], end: true },
  { to: '/existencias', texto: 'Existencias', roles: ['administrador', 'gerente'] },
  { to: '/traspasos', texto: 'Traspasos', roles: ['administrador', 'gerente'] },
  { to: '/reportes', texto: 'Reportes', roles: ['administrador', 'gerente'] },
  { to: '/carga', texto: 'Carga inicial', roles: ['administrador', 'gerente'] },
];

export const enlacesPara = (rol) => ENLACES.filter((e) => e.roles.includes(rol));
