// Repositorio simulado: misma interfaz que apiRepository, con datos en memoria.
// Permite usar y presentar la web sin Docker. Replica las reglas básicas de la API
// (código de barras único, cantidades no negativas, gerente limitado a su sucursal).
import { ApiError } from '../api/httpClient.js';
import { puedeCambiarEstado, puedeVer, transicionValida } from '../pages/traspasos.js';

const sucursales = [
  { id: 1, nombre: 'Huauchinango', ubicacion: 'Matriz - Huauchinango, Puebla' },
  { id: 2, nombre: 'Zacatlán', ubicacion: 'Zacatlán, Puebla' },
  { id: 3, nombre: 'Chignahuapan', ubicacion: 'Chignahuapan, Puebla' },
  { id: 4, nombre: 'Ahuazotepec', ubicacion: 'Ahuazotepec, Puebla' },
  { id: 5, nombre: 'Xicotepec', ubicacion: 'Xicotepec, Puebla' },
];

const prendas = [
  { id: 1, codigo_barras: '7501000000011', descripcion: 'Blusa manga corta lisa', marca: 'Lizz', categoria: 'Blusas', temporada: 'Primavera-Verano', foto_url: '/fotos-demo/1-blusa.png', umbral_alerta: 2, activa: true },
  { id: 2, codigo_barras: '7501000000028', descripcion: 'Jeans tiro alto', marca: 'Lizz', categoria: 'Pantalones', temporada: 'Todo el anio', foto_url: '/fotos-demo/2-jeans.png', umbral_alerta: 2, activa: true },
  { id: 3, codigo_barras: '7501000000035', descripcion: 'Vestido floral midi', marca: 'Lizz', categoria: 'Vestidos', temporada: 'Primavera-Verano', foto_url: '/fotos-demo/3-vestido.png', umbral_alerta: 2, activa: true },
  { id: 4, codigo_barras: '7501000000042', descripcion: 'Suéter tejido cuello alto', marca: 'Lizz', categoria: 'Suéteres', temporada: 'Otono-Invierno', foto_url: '/fotos-demo/4-sueter.png', umbral_alerta: 3, activa: true },
];

let inventario = [
  [1, 1, 'M', 'Blanco', 6], [1, 2, 'M', 'Blanco', 3], [1, 3, 'M', 'Blanco', 0], [1, 1, 'G', 'Blanco', 2],
  [2, 1, '28', 'Azul', 4], [2, 4, '28', 'Azul', 5], [2, 5, '30', 'Negro', 1],
  [3, 2, 'CH', 'Rosa', 2], [3, 5, 'M', 'Rosa', 7],
  [4, 3, 'M', 'Gris', 5], [4, 1, 'G', 'Gris', 1],
].map(([id_prenda, id_sucursal, talla, color, cantidad], i) => ({ id: i + 1, id_prenda, id_sucursal, talla, color, cantidad }));

// Avisos de ejemplo de los usuarios demo (1: administradora, 2: gerente de Huauchinango).
// En la API los crea el flujo de traspasos; aquí se fijan para poder ver la campana sin Docker.
// Corresponden a los traspasos de ejemplo de abajo (#1 pide piezas a Huauchinango; #3 y #4 los pidió el gerente).
const haceMin = (m) => new Date(Date.now() - m * 60000).toISOString();
let notificaciones = [
  [1, 2, 1, 'TRASPASO_SOLICITADO', 'Nueva solicitud de traspaso #1 de Zacatlán: 3 pieza(s)', false, 110],
  [2, 2, 3, 'TRASPASO_EN_CAMINO', 'Tu traspaso #3 va en camino', false, 60 * 28],
  [3, 2, 4, 'TRASPASO_RECIBIDO', 'Tu traspaso #4 fue recibido y el inventario ya se actualizó', true, 60 * 70],
  [4, 2, 4, 'TRASPASO_APROBADO', 'Tu solicitud de traspaso #4 fue aprobada', true, 60 * 71],
  [5, 1, 2, 'TRASPASO_APROBADO', 'El traspaso #2 de Huauchinango a Chignahuapan fue aprobado', false, 60 * 19],
].map(([id, id_usuario, id_traspaso, tipo, mensaje, leida, minutos]) => ({
  id, id_usuario, id_traspaso, tipo, mensaje, leida, creada_en: haceMin(minutos),
}));
const sinDueno = ({ id_usuario: _u, ...n }) => n;

// Cuentas de ejemplo para la gestión de usuarios (los ids 1 y 2 son los usuarios demo).
// `username` solo vive en Keycloak; aquí se guarda para simular su regla de usuario único.
let usuarios = [
  [1, 'Dueña Moda de Liz', 'liz@modadeliz.mx', 'liz', 'administrador', null, true, 400],
  [2, 'Gerente Huauchinango', 'gerente.huauchinango@modadeliz.mx', 'gerente.huauchinango', 'gerente', 1, true, 300],
  [3, 'Rosa Martínez', 'rosa.martinez@modadeliz.mx', 'rosa.martinez', 'gerente', 2, true, 290],
  [10, 'Ana López', 'ana.lopez@modadeliz.mx', 'ana.lopez', 'empleado', 1, true, 120],
  [11, 'Luis Pérez', 'luis.perez@modadeliz.mx', 'luis.perez', 'empleado', 5, true, 100],
  [12, 'Carmen Ruiz', 'carmen.ruiz@modadeliz.mx', 'carmen.ruiz', 'empleado', 3, true, 80],
  [13, 'Jorge Vega', 'jorge.vega@modadeliz.mx', 'jorge.vega', 'empleado', 4, false, 60],
].map(([id, nombre, email, username, rol, id_sucursal_asignada, activo, dias]) => ({
  id, nombre, email, username, id_keycloak: `demo-${id}`, rol, id_sucursal_asignada, activo,
  creado_en: new Date(Date.now() - dias * 86400000).toISOString(),
}));
const sinUsername = ({ username: _u, ...u }) => u;

// Traspasos de ejemplo, uno por estado, para probar la mesa de control sin la API.
// Las personas son las de los usuarios demo (ids 1 y 2) más sus compañeros de otras sucursales.
const personas = {
  1: 'Dueña Moda de Liz', 2: 'Gerente Huauchinango', 3: 'Empleado Zacatlán', 4: 'Empleado Chignahuapan',
  5: 'Gerente Zacatlán', 6: 'Gerente Chignahuapan', 8: 'Gerente Ahuazotepec',
};
const nombrePersona = (id) => personas[id] ?? `Usuario ${id}`;
const hace = (horas) => new Date(Date.now() - horas * 3600 * 1000).toISOString();
const renglon = (id_prenda, talla, color, cantidad) => {
  const p = prendas.find((x) => x.id === id_prenda);
  return { id_prenda, codigo_barras: p.codigo_barras, descripcion: p.descripcion, talla, color, cantidad };
};
const nuevoTraspaso = (id, estado, horas, origen, destino, solicita, aprueba, detalle) => ({
  id, estado,
  id_sucursal_origen: origen, sucursal_origen: sucursales.find((s) => s.id === origen).nombre,
  id_sucursal_destino: destino, sucursal_destino: sucursales.find((s) => s.id === destino).nombre,
  usuario_solicita: solicita, solicitante: nombrePersona(solicita),
  usuario_aprueba: aprueba ?? null, aprobador: aprueba ? nombrePersona(aprueba) : null,
  fecha_solicitud: hace(horas), fecha_actualizacion: hace(horas),
  detalle,
});
const traspasos = [
  nuevoTraspaso(1, 'SOLICITADO', 2, 1, 2, 3, null, [renglon(1, 'M', 'Blanco', 2), renglon(2, '28', 'Azul', 1)]),
  nuevoTraspaso(2, 'APROBADO', 20, 1, 3, 4, 2, [renglon(2, '28', 'Azul', 2)]),
  nuevoTraspaso(3, 'EN_CAMINO', 30, 4, 1, 2, 8, [renglon(2, '28', 'Azul', 3)]),
  nuevoTraspaso(4, 'RECIBIDO', 72, 2, 1, 2, 5, [renglon(1, 'M', 'Blanco', 1)]),
  nuevoTraspaso(5, 'RECHAZADO', 48, 3, 2, 3, 6, [renglon(4, 'M', 'Gris', 2)]),
  nuevoTraspaso(6, 'SOLICITADO', 26, 2, 1, 2, null, [renglon(3, 'CH', 'Rosa', 1)]),
];

// Ventas de ejemplo (un día, una prenda, una sucursal) para el reporte de más vendidos del modo demo.
const ventas = [
  ['2026-11-03', 1, 1, 3], ['2026-11-10', 2, 1, 2], ['2026-11-18', 1, 2, 4], ['2026-11-21', 3, 2, 5],
  ['2026-11-22', 1, 1, 2], ['2026-11-24', 4, 3, 1], ['2026-11-27', 2, 4, 3], ['2026-11-29', 3, 5, 2],
].map(([fecha, id_prenda, id_sucursal, piezas]) => ({ fecha, id_prenda, id_sucursal, piezas }));

// Historial de movimientos por existencia (tabla historial_auditoria_inventario de la API).
// Cada existencia de ejemplo arranca con un alta y unas ventas que terminan en su cantidad actual;
// la carga de inventario y los traspasos recibidos del modo demo agregan movimientos nuevos.
const GERENTES_DEMO = { 1: 'Gerente Huauchinango', 2: 'Gerente Zacatlán', 3: 'Gerente Chignahuapan', 4: 'Gerente Ahuazotepec', 5: 'Gerente Xicotepec' };
let movimientos = [];
const registrarMovimiento = (idInventario, tipo, anterior, nueva, usuario, fecha = new Date().toISOString()) => {
  movimientos = [...movimientos, {
    id: movimientos.length + 1, id_inventario: idInventario, tipo_movimiento: tipo,
    cantidad_anterior: anterior, cantidad_nueva: nueva, usuario, timestamp: fecha,
  }];
};
for (const i of inventario) {
  const ventas = (i.id % 3) + 1;
  const ajuste = i.id % 4 === 0 ? 1 : 0; // algunas existencias tienen un conteo corregido
  let cantidad = i.cantidad + ventas + ajuste;
  const diasAtras = (d) => new Date(Date.now() - d * 86400000 - i.id * 3600000).toISOString();
  registrarMovimiento(i.id, 'alta', 0, cantidad, 'Dueña Moda de Liz', diasAtras(20));
  if (ajuste) { registrarMovimiento(i.id, 'ajuste', cantidad, cantidad - 1, GERENTES_DEMO[i.id_sucursal], diasAtras(12)); cantidad -= 1; }
  for (let v = 0; v < ventas; v += 1) {
    registrarMovimiento(i.id, 'venta', cantidad, cantidad - 1, `Vendedora ${nombreSucursalDe(i.id_sucursal)}`, diasAtras(8 - v * 2));
    cantidad -= 1;
  }
}
function nombreSucursalDe(id) { return sucursales.find((s) => s.id === id)?.nombre; }

const delay = (v) => new Promise((r) => setTimeout(() => r(structuredClone(v)), 250));
const incluye = (txt, q) => (txt || '').toLowerCase().includes(q.trim().toLowerCase());
const nombreSucursal = (id) => sucursales.find((s) => s.id === id)?.nombre;

export function createMockRepository(usuario) {
  const verificarSucursal = (idSucursal) => {
    if (usuario.rol !== 'administrador' && usuario.sucursalId !== idSucursal) {
      throw new ApiError(403, 'PROHIBIDO', 'Solo puedes operar sobre tu propia sucursal');
    }
  };
  const existencias = (idPrenda) =>
    inventario
      .filter((i) => i.id_prenda === idPrenda)
      .map((i) => ({ id: i.id, id_sucursal: i.id_sucursal, sucursal: nombreSucursal(i.id_sucursal), talla: i.talla, color: i.color, cantidad: i.cantidad }));
  const traspasoVisible = (id) => {
    const t = traspasos.find((x) => x.id === Number(id));
    if (!t) throw new ApiError(404, 'NO_ENCONTRADO', 'No se encontró lo que buscabas.');
    if (!puedeVer(usuario, t)) throw new ApiError(403, 'PROHIBIDO', 'No puedes ver este traspaso');
    return t;
  };
  // Resta del origen y suma al destino. Primero se revisa todo, para no dejar un movimiento a medias.
  const moverStock = (t) => {
    const fila = (idSucursal, d) => inventario.find((i) => i.id_prenda === d.id_prenda && i.id_sucursal === idSucursal
      && i.talla === d.talla && i.color.toLowerCase() === d.color.toLowerCase());
    for (const d of t.detalle) {
      const origen = fila(t.id_sucursal_origen, d);
      if (!origen || origen.cantidad < d.cantidad) {
        throw new ApiError(409, 'STOCK_INSUFICIENTE',
          `El origen ya no tiene ${d.cantidad} pieza(s) de "${d.descripcion}" talla ${d.talla} color ${d.color} (tiene ${origen?.cantidad ?? 0})`);
      }
    }
    for (const d of t.detalle) {
      const origen = fila(t.id_sucursal_origen, d);
      registrarMovimiento(origen.id, 'traspaso', origen.cantidad, origen.cantidad - d.cantidad, usuario.nombre);
      origen.cantidad -= d.cantidad;
      const destino = fila(t.id_sucursal_destino, d);
      if (destino) {
        registrarMovimiento(destino.id, 'traspaso', destino.cantidad, destino.cantidad + d.cantidad, usuario.nombre);
        destino.cantidad += d.cantidad;
      } else {
        const nueva = { id: Math.max(0, ...inventario.map((i) => i.id)) + 1, id_prenda: d.id_prenda, id_sucursal: t.id_sucursal_destino, talla: origen.talla, color: origen.color, cantidad: d.cantidad };
        inventario = [...inventario, nueva];
        registrarMovimiento(nueva.id, 'traspaso', 0, d.cantidad, usuario.nombre);
      }
    }
  };
  // A qué sucursal puede acceder en los reportes: la administradora a la que pida o a todas; el gerente solo a la suya
  const alcanceReporte = (sucursalId) => {
    const suc = sucursalId ? Number(sucursalId) : undefined;
    if (usuario.rol === 'administrador') return suc;
    if (usuario.rol === 'gerente') {
      if (suc && suc !== usuario.sucursalId) throw new ApiError(403, 'PROHIBIDO', 'Solo puedes consultar los reportes de tu sucursal');
      return usuario.sucursalId;
    }
    throw new ApiError(403, 'PROHIBIDO', 'Tu rol no puede consultar reportes');
  };
  const armarExistencias = ({ sucursalId } = {}) => {
    const suc = alcanceReporte(sucursalId);
    return {
      generado_en: new Date().toISOString(),
      sucursales: sucursales.filter((s) => !suc || s.id === suc).map((s) => {
        const detalle = inventario
          .filter((i) => i.id_sucursal === s.id && i.cantidad > 0)
          .map((i) => {
            const p = prendas.find((x) => x.id === i.id_prenda);
            return { id_prenda: p.id, descripcion: p.descripcion, talla: i.talla, color: i.color, cantidad: i.cantidad, activa: p.activa };
          })
          .filter((d) => d.activa)
          .map(({ activa, ...resto }) => resto)
          .sort((a, b) => a.descripcion.localeCompare(b.descripcion) || a.talla.localeCompare(b.talla));
        return {
          id_sucursal: s.id, sucursal: s.nombre,
          productos_distintos: new Set(detalle.map((d) => d.id_prenda)).size,
          piezas: detalle.reduce((n, d) => n + d.cantidad, 0),
          detalle,
        };
      }),
    };
  };
  const armarMasVendidos = ({ sucursalId, desde, hasta, limite = 10 } = {}) => {
    if (usuario.rol !== 'administrador') throw new ApiError(403, 'PROHIBIDO', 'Solo el administrador puede ver lo más vendido');
    if (desde && hasta && desde > hasta) throw new ApiError(400, 'DATOS_INVALIDOS', 'La fecha "desde" no puede ser posterior a "hasta"');
    const suc = sucursalId ? Number(sucursalId) : undefined;
    const totales = new Map();
    ventas
      .filter((v) => (!suc || v.id_sucursal === suc) && (!desde || v.fecha >= desde) && (!hasta || v.fecha <= hasta))
      .forEach((v) => totales.set(v.id_prenda, (totales.get(v.id_prenda) ?? 0) + v.piezas));
    const items = [...totales.entries()]
      .map(([id_prenda, piezas_vendidas]) => ({
        id_prenda, descripcion: prendas.find((p) => p.id === id_prenda).descripcion,
        id_sucursal: suc ?? null, sucursal: suc ? nombreSucursal(suc) : null, piezas_vendidas,
      }))
      .sort((a, b) => b.piezas_vendidas - a.piezas_vendidas || a.descripcion.localeCompare(b.descripcion))
      .slice(0, Number(limite));
    return { desde: desde || null, hasta: hasta || null, items };
  };
  const armarStockBajo = ({ sucursalId } = {}) => {
    const suc = alcanceReporte(sucursalId);
    const items = inventario
      .map((i) => {
        const p = prendas.find((x) => x.id === i.id_prenda);
        return { id: i.id, id_prenda: p.id, descripcion: p.descripcion, id_sucursal: i.id_sucursal, sucursal: nombreSucursal(i.id_sucursal), talla: i.talla, color: i.color, cantidad: i.cantidad, umbral_alerta: p.umbral_alerta };
      })
      .filter((i) => (!suc || i.id_sucursal === suc) && i.cantidad <= i.umbral_alerta)
      .sort((a, b) => a.descripcion.localeCompare(b.descripcion) || a.id_sucursal - b.id_sucursal);
    return { generado_en: new Date().toISOString(), items };
  };
  // En modo demo no hay PDF ni Excel: se descarga un CSV con las mismas filas que se ven en pantalla.
  const aCsv = (clave, reporte) => {
    const filas = clave === 'existencias'
      ? [['Sucursal', 'Prenda', 'Talla', 'Color', 'Piezas'], ...reporte.sucursales.flatMap((s) => s.detalle.map((d) => [s.sucursal, d.descripcion, d.talla, d.color, d.cantidad]))]
      : clave === 'mas-vendidos'
        ? [['Posición', 'Prenda', 'Piezas vendidas'], ...reporte.items.map((it, i) => [i + 1, it.descripcion, it.piezas_vendidas])]
        : [['Prenda', 'Sucursal', 'Talla', 'Color', 'Piezas', 'Umbral'], ...reporte.items.map((it) => [it.descripcion, it.sucursal, it.talla, it.color, it.cantidad, it.umbral_alerta])];
    return filas.map((f) => f.map((c) => `"${String(c).replaceAll('"', '""')}"`).join(',')).join('\r\n');
  };
  const buscarPrenda = (id) => {
    const p = prendas.find((x) => x.id === Number(id));
    if (!p) throw new ApiError(404, 'NO_ENCONTRADO', 'No se encontró lo que buscabas.');
    return p;
  };

  return {
    getMe: () => delay(usuario),
    listSucursales: () => delay(sucursales),

    async buscarPrendas({ q, codigo, categoria, talla, color, sucursalId } = {}) {
      const res = prendas
        .filter((p) => p.activa)
        .filter((p) => !codigo || p.codigo_barras === codigo)
        .filter((p) => !q || incluye(p.descripcion, q) || incluye(p.marca, q))
        .filter((p) => !categoria || incluye(p.categoria, categoria))
        .filter((p) => {
          if (!talla && !color && !sucursalId) return true;
          return inventario.some((i) => i.id_prenda === p.id
            && (!talla || i.talla.toUpperCase() === talla.trim().toUpperCase())
            && (!color || incluye(i.color, color))
            && (!sucursalId || i.id_sucursal === Number(sucursalId)));
        })
        .map((p) => ({ ...p, existencia_total: existencias(p.id).reduce((s, e) => s + e.cantidad, 0) }))
        .sort((a, b) => a.descripcion.localeCompare(b.descripcion));
      return delay(res);
    },

    getPrenda: async (id) => delay({ ...buscarPrenda(id), existencias: existencias(Number(id)) }),

    async getPrendaPorCodigo(codigo) {
      const p = prendas.find((x) => x.codigo_barras === codigo);
      if (!p) throw new ApiError(404, 'NO_ENCONTRADO', 'No se encontró lo que buscabas.');
      return delay({ ...p, existencias: existencias(p.id) });
    },

    async crearPrenda(datos) {
      if (prendas.some((p) => p.codigo_barras === datos.codigo_barras)) {
        throw new ApiError(409, 'CODIGO_DUPLICADO', 'Ya existe una prenda con ese código de barras');
      }
      const nueva = { id: Math.max(0, ...prendas.map((p) => p.id)) + 1, marca: null, categoria: null, temporada: null, foto_url: null, umbral_alerta: 2, activa: true, ...datos };
      prendas.push(nueva);
      return delay(nueva);
    },

    async actualizarPrenda(id, datos) {
      const p = buscarPrenda(id);
      Object.entries(datos).forEach(([k, v]) => { if (v !== undefined) p[k] = v; });
      return delay(p);
    },

    // En modo demo la foto vive solo en memoria del navegador (se pierde al recargar)
    async subirFoto(id, archivo) {
      const p = buscarPrenda(id);
      p.foto_url = URL.createObjectURL(archivo);
      return delay({ ...p, existencias: existencias(Number(id)) });
    },

    async desactivarPrenda(id) {
      const p = buscarPrenda(id);
      p.activa = false;
      return delay(p);
    },

    async listInventario({ sucursalId, prendaId, bajoUmbral } = {}) {
      let suc = sucursalId ? Number(sucursalId) : undefined;
      if (usuario.rol === 'gerente') {
        if (suc && suc !== usuario.sucursalId) throw new ApiError(403, 'PROHIBIDO', 'No tienes permiso para esta acción.');
        suc = usuario.sucursalId;
      }
      const res = inventario
        .map((i) => {
          const p = prendas.find((x) => x.id === i.id_prenda);
          return { ...i, codigo_barras: p.codigo_barras, descripcion: p.descripcion, sucursal: nombreSucursal(i.id_sucursal), umbral_alerta: p.umbral_alerta };
        })
        .filter((i) => !suc || i.id_sucursal === suc)
        .filter((i) => !prendaId || i.id_prenda === Number(prendaId))
        .filter((i) => !bajoUmbral || i.cantidad <= i.umbral_alerta)
        .sort((a, b) => a.descripcion.localeCompare(b.descripcion) || a.id_sucursal - b.id_sucursal);
      return delay(res);
    },

    async fijarExistencia({ idPrenda, idSucursal, talla, color, cantidad }) {
      verificarSucursal(idSucursal);
      buscarPrenda(idPrenda);
      if (!Number.isInteger(cantidad) || cantidad < 0) {
        throw new ApiError(400, 'DATOS_INVALIDOS', 'La cantidad debe ser un entero mayor o igual a 0');
      }
      let fila = inventario.find((i) => i.id_prenda === idPrenda && i.id_sucursal === idSucursal && i.talla === talla && i.color === color);
      if (fila) {
        registrarMovimiento(fila.id, 'ajuste', fila.cantidad, cantidad, usuario.nombre);
        fila.cantidad = cantidad;
      } else {
        fila = { id: Math.max(0, ...inventario.map((i) => i.id)) + 1, id_prenda: idPrenda, id_sucursal: idSucursal, talla, color, cantidad };
        inventario = [...inventario, fila];
        registrarMovimiento(fila.id, 'alta', 0, cantidad, usuario.nombre);
      }
      return delay(fila);
    },

    // Igual que POST /inventario/entradas: suma sin distinguir mayúsculas y devuelve la cantidad anterior
    async sumarExistencia({ idPrenda, idSucursal, talla, color, cantidad }) {
      verificarSucursal(idSucursal);
      buscarPrenda(idPrenda);
      if (!Number.isInteger(cantidad) || cantidad < 1) {
        throw new ApiError(400, 'DATOS_INVALIDOS', 'La cantidad debe ser un entero mayor o igual a 1');
      }
      const igual = (a, b) => a.toLowerCase() === b.toLowerCase();
      let fila = inventario.find((i) => i.id_prenda === idPrenda && i.id_sucursal === idSucursal && igual(i.talla, talla) && igual(i.color, color));
      const anterior = fila ? fila.cantidad : 0;
      if (fila) {
        fila.cantidad = anterior + cantidad;
      } else {
        fila = { id: Math.max(0, ...inventario.map((i) => i.id)) + 1, id_prenda: idPrenda, id_sucursal: idSucursal, talla, color, cantidad };
        inventario = [...inventario, fila];
      }
      registrarMovimiento(fila.id, anterior ? 'ajuste' : 'alta', anterior, fila.cantidad, usuario.nombre);
      return delay({ ...fila, cantidad_anterior: anterior });
    },

    // ---------- Notificaciones (mismas reglas que api/src/services/notificacionesService.js) ----------
    async listNotificaciones({ soloNoLeidas, limite = 50 } = {}) {
      const solo = soloNoLeidas === true || soloNoLeidas === 'true';
      const res = notificaciones
        .filter((n) => n.id_usuario === usuario.id && (!solo || !n.leida))
        .sort((a, b) => b.creada_en.localeCompare(a.creada_en) || b.id - a.id)
        .slice(0, Number(limite))
        .map(sinDueno);
      return delay(res);
    },

    resumenNotificaciones: async () =>
      delay({ no_leidas: notificaciones.filter((n) => n.id_usuario === usuario.id && !n.leida).length }),

    async marcarNotificacionLeida(id) {
      // Un aviso ajeno responde igual que uno inexistente, para no revelar que existe
      const n = notificaciones.find((x) => x.id === Number(id) && x.id_usuario === usuario.id);
      if (!n) throw new ApiError(404, 'NO_ENCONTRADO', 'No se encontró lo que buscabas.');
      n.leida = true;
      return delay(sinDueno(n));
    },

    async marcarNotificacionesLeidas() {
      const mias = notificaciones.filter((n) => n.id_usuario === usuario.id && !n.leida);
      mias.forEach((n) => { n.leida = true; });
      return delay({ marcadas: mias.length });
    },

    // ---------- Usuarios (mismas reglas que api/src/services/usuariosService.js) ----------
    async listUsuarios({ sucursalId, activo } = {}) {
      soloAdmin();
      const res = usuarios
        .filter((u) => !sucursalId || u.id_sucursal_asignada === Number(sucursalId))
        .filter((u) => activo === undefined || u.activo === (activo === true || activo === 'true'))
        .map(sinUsername);
      return delay(res);
    },

    getUsuario: async (id) => { soloAdmin(); return delay(sinUsername(buscarUsuario(id))); },

    async crearUsuario({ nombre, email, username, password, rol, sucursalId }) {
      soloAdmin();
      if (!nombre || nombre.length < 2 || !email || !username || username.length < 3 || !password || password.length < 8) {
        throw new ApiError(400, 'DATOS_INVALIDOS', 'La petición tiene datos inválidos');
      }
      validarSucursalDe(rol, sucursalId);
      const igual = (a, b) => a.toLowerCase() === b.toLowerCase();
      if (usuarios.some((u) => igual(u.username, username) || igual(u.email, email))) {
        throw new ApiError(409, 'USUARIO_DUPLICADO', 'Ya existe ese usuario o correo en Keycloak');
      }
      const id = Math.max(0, ...usuarios.map((u) => u.id)) + 1;
      const nuevo = {
        id, nombre, email, username, id_keycloak: `demo-${id}`, rol,
        id_sucursal_asignada: sucursalId ?? null, activo: true, creado_en: new Date().toISOString(),
      };
      usuarios = [...usuarios, nuevo];
      return delay(sinUsername(nuevo));
    },

    async actualizarUsuario(id, { nombre, email, rol, sucursalId }) {
      soloAdmin();
      const u = buscarUsuario(id);
      validarSucursalDe(rol ?? u.rol, sucursalId ?? u.id_sucursal_asignada);
      if (email && usuarios.some((x) => x.id !== u.id && x.email.toLowerCase() === email.toLowerCase())) {
        throw new ApiError(409, 'DUPLICADO', 'Ya existe un registro con esos datos');
      }
      // Como la API (COALESCE): lo que no se envía se conserva, incluida la sucursal
      Object.assign(u, {
        nombre: nombre ?? u.nombre, email: email ?? u.email, rol: rol ?? u.rol,
        id_sucursal_asignada: sucursalId ?? u.id_sucursal_asignada,
      });
      return delay(sinUsername(u));
    },

    async cambiarActivoUsuario(id, activo) {
      soloAdmin();
      const u = buscarUsuario(id);
      if (!activo && u.id === usuario.id) {
        throw new ApiError(400, 'AUTODESACTIVACION', 'No puedes desactivar tu propia cuenta');
      }
      u.activo = activo;
      return delay(sinUsername(u));
    },

    // Igual que GET /inventario/{id}/historial: solo administradora y gerentes (el gerente, solo su sucursal),
    // más reciente primero, máximo 100
    async historialInventario(id) {
      if (usuario.rol !== 'administrador' && usuario.rol !== 'gerente') {
        throw new ApiError(403, 'PROHIBIDO', 'No tienes permiso para esta acción.');
      }
      const existencia = inventario.find((i) => i.id === Number(id));
      if (!existencia) throw new ApiError(404, 'NO_ENCONTRADO', 'No se encontró lo que buscabas.');
      if (usuario.rol === 'gerente' && existencia.id_sucursal !== usuario.sucursalId) {
        throw new ApiError(403, 'PROHIBIDO', 'Solo puedes consultar tu propia sucursal.');
      }
      const res = movimientos
        .filter((m) => m.id_inventario === Number(id))
        .sort((a, b) => b.timestamp.localeCompare(a.timestamp) || b.id - a.id)
        .slice(0, 100)
        .map(({ id_inventario: _i, ...m }) => m);
      return delay(res);
    },

    async listTraspasos({ estado, sucursalId } = {}) {
      const suc = sucursalId ? Number(sucursalId) : undefined;
      const res = traspasos
        .filter((t) => puedeVer(usuario, t))
        .filter((t) => !estado || t.estado === estado)
        .filter((t) => !suc || t.id_sucursal_origen === suc || t.id_sucursal_destino === suc)
        .sort((a, b) => b.fecha_solicitud.localeCompare(a.fecha_solicitud) || b.id - a.id);
      return delay(res);
    },

    async getTraspaso(id) {
      return delay(traspasoVisible(id));
    },

    // Mismas reglas y errores que PATCH /traspasos/{id}/estado. Al recibir se mueve el stock.
    async cambiarEstadoTraspaso(id, estado) {
      const t = traspasoVisible(id);
      if (!puedeCambiarEstado(usuario, t, estado)) {
        throw new ApiError(403, 'PROHIBIDO', `Tu rol o sucursal no puede marcar este traspaso como ${estado}`);
      }
      if (!transicionValida(t.estado, estado)) {
        throw new ApiError(409, 'TRANSICION_NO_PERMITIDA', `No se puede pasar de ${t.estado} a ${estado}`);
      }
      if (estado === 'RECIBIDO') moverStock(t);
      t.estado = estado;
      t.fecha_actualizacion = new Date().toISOString();
      if (estado === 'APROBADO' || estado === 'RECHAZADO') {
        t.usuario_aprueba = usuario.id;
        t.aprobador = usuario.nombre;
      }
      return delay(t);
    },

    async reporteExistencias(filtros) { return delay(armarExistencias(filtros)); },
    async reporteMasVendidos(filtros) { return delay(armarMasVendidos(filtros)); },
    async reporteStockBajo(filtros) { return delay(armarStockBajo(filtros)); },

    async descargarReporte(clave, filtros = {}) {
      const armar = { existencias: armarExistencias, 'mas-vendidos': armarMasVendidos, 'stock-bajo': armarStockBajo }[clave];
      if (!armar) throw new ApiError(404, 'NO_ENCONTRADO', 'No se encontró lo que buscabas.');
      const csv = aCsv(clave, armar(filtros));
      return { blob: new Blob(['﻿', csv], { type: 'text/csv;charset=utf-8' }), nombre: `${clave}-${new Date().toISOString().slice(0, 10)}.csv` };
    },
  };

  function soloAdmin() {
    if (usuario.rol !== 'administrador') throw new ApiError(403, 'PROHIBIDO', 'No tienes permiso para esta acción.');
  }
}

function buscarUsuario(id) {
  const u = usuarios.find((x) => x.id === Number(id));
  if (!u) throw new ApiError(404, 'NO_ENCONTRADO', 'No se encontró lo que buscabas.');
  return u;
}

function validarSucursalDe(rol, sucursalId) {
  if (!['administrador', 'gerente', 'empleado'].includes(rol)) {
    throw new ApiError(400, 'DATOS_INVALIDOS', 'La petición tiene datos inválidos');
  }
  if (rol !== 'administrador' && !sucursalId) {
    throw new ApiError(400, 'SUCURSAL_REQUERIDA', 'Gerente y empleado necesitan una sucursal');
  }
  if (sucursalId && !sucursales.some((s) => s.id === Number(sucursalId))) {
    throw new ApiError(404, 'NO_ENCONTRADO', 'No se encontró lo que buscabas.');
  }
}
