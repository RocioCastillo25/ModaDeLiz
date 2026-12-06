// P-04: Huauchinango pide a Zacatlán 1 Blusa manga corta lisa M Blanco; Zacatlán aprueba y envía;
// Huauchinango recibe. Se revisan existencias, avisos y que otro usuario no vea los avisos.
const { token, api } = require('./lib');
(async () => {
  const admin = await token('admin.lizz');
  const gh = await token('gerente.huauchinango');
  const gz = await token('gerente.zacatlan');
  const emp = await token('empleado.huauchinango');

  const blusa = async () => {
    const inv = (await api(admin, 'GET', '/inventario?prendaId=1')).datos;
    const f = (s) => inv.find((i) => i.id_sucursal === s && i.talla === 'M' && i.color === 'Blanco')?.cantidad ?? 0;
    return { zacatlan: f(2), huauchinango: f(1) };
  };
  const avisos = async (t, idT) => (await api(t, 'GET', '/notificaciones?limite=100')).datos
    .filter((n) => n.id_traspaso === idT).map((n) => n.tipo);

  console.log('gerente.zacatlan ve inventario de sucursales:',
    [...new Set((await api(gz, 'GET', '/inventario')).datos.map((i) => i.sucursal))].join(', '));
  console.log('gerente.zacatlan pide inventario de Huauchinango ->', (await api(gz, 'GET', '/inventario?sucursalId=1')).status);

  const antes = await blusa();
  console.log('antes:', JSON.stringify(antes));

  const c = await api(gh, 'POST', '/traspasos', { idSucursalOrigen: 2, detalle: [{ idPrenda: 1, talla: 'M', color: 'Blanco', cantidad: 1 }] });
  console.log('solicitar (gerente.huauchinango) ->', c.status, c.datos.estado ?? c.datos.error);
  const idT = c.datos.id;
  console.log('aviso al origen (gerente.zacatlan):', (await avisos(gz, idT)).join(', ') || 'ninguno');

  const paso = async (t, quien, estado) => {
    const r = await api(t, 'PATCH', `/traspasos/${idT}/estado`, { estado });
    console.log(`${estado} (${quien}) ->`, r.status, r.datos.estado ?? r.datos.error);
  };
  await paso(gh, 'gerente.huauchinango, quien solicitó', 'APROBADO'); // debe negarse
  await paso(gz, 'gerente.zacatlan', 'APROBADO');
  await paso(gh, 'gerente.huauchinango, destino', 'EN_CAMINO'); // debe negarse: lo marca el origen
  await paso(gz, 'gerente.zacatlan', 'EN_CAMINO');
  await paso(gz, 'gerente.zacatlan, origen', 'RECIBIDO'); // debe negarse: lo marca el destino
  await paso(gh, 'gerente.huauchinango', 'RECIBIDO');

  const despues = await blusa();
  console.log('después:', JSON.stringify(despues));
  console.log('avisos de quien solicitó (gerente.huauchinango):', (await avisos(gh, idT)).join(', '));
  console.log('avisos del traspaso que ve empleado.huauchinango:', (await avisos(emp, idT)).join(', ') || 'ninguno');
  console.log('empleado ve el traspaso ->', (await api(emp, 'GET', `/traspasos/${idT}`)).status);
  console.log('traspaso', idT);
})().catch((e) => { console.error('FALLO', e.message); process.exit(1); });
