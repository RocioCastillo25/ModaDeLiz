// P-02: dos sesiones de empleado venden al mismo tiempo la última pieza.
// Inventario 11: Suéter tejido cuello alto, Huauchinango, G, Gris (cantidad 1).
const { token, api } = require('./lib');
const ID = 11;
(async () => {
  const admin = await token('admin.lizz');
  const s1 = await token('empleado.huauchinango');
  const s2 = await token('empleado.huauchinango'); // segunda sesión independiente
  const fila = async () => (await api(admin, 'GET', '/inventario?sucursalId=1')).datos.find((i) => i.id === ID);
  for (let ronda = 1; ronda <= 3; ronda++) {
    const antes = await fila();
    if (antes.cantidad !== 1) {
      await api(admin, 'PUT', '/inventario', { idPrenda: antes.id_prenda, idSucursal: 1, talla: antes.talla, color: antes.color, cantidad: 1 });
    }
    const [a, b] = await Promise.all([
      api(s1, 'POST', '/ventas', { idInventario: ID, cantidad: 1 }),
      api(s2, 'POST', '/ventas', { idInventario: ID, cantidad: 1 }),
    ]);
    const despues = await fila();
    const err = (r) => (r.status >= 400 ? ` ${r.datos.error}` : '');
    console.log(`ronda ${ronda}: sesión 1 -> ${a.status}${err(a)} · sesión 2 -> ${b.status}${err(b)} · existencia final ${despues.cantidad}`);
  }
  // Se deja la existencia como estaba (1 pieza)
  const f = await fila();
  await api(admin, 'PUT', '/inventario', { idPrenda: f.id_prenda, idSucursal: 1, talla: f.talla, color: f.color, cantidad: 1 });
  console.log('existencia restaurada a', (await fila()).cantidad);
})().catch((e) => { console.error('FALLO', e.message); process.exit(1); });
