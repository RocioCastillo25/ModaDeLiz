// Pruebas de la gestión de usuarios (WEB-04, solo administradora) sobre el repositorio simulado,
// que replica las reglas de la API: sucursal obligatoria para gerente y empleado, usuario y correo
// únicos, nadie se desactiva a sí mismo y solo la administradora entra.
import { test, describe } from 'node:test';
import assert from 'node:assert/strict';

import { createMockRepository } from '../src/repositories/mockRepository.js';
import {
  USUARIO_VACIO, aCuerpo, aFormulario, errorDeApi, filtrarUsuarios, sugerirUsername, validarUsuario,
} from '../src/pages/usuarios.js';

const admin = { id: 1, nombre: 'Dueña', rol: 'administrador', sucursalId: null };
const gerente = { id: 2, nombre: 'Gerente', rol: 'gerente', sucursalId: 1 };
const formValido = {
  ...USUARIO_VACIO, nombre: 'Paola Díaz', email: 'paola.diaz@modadeliz.mx', username: 'paola.diaz',
  password: 'secreta123', confirmar: 'secreta123', rol: 'empleado', sucursalId: '2',
};

describe('WEB-04 · Validación del formulario de usuarios', () => {
  test('un alta completa no tiene errores', () => {
    assert.deepEqual(validarUsuario(formValido, true), {});
  });

  test('explica cada campo inválido', () => {
    const e = validarUsuario({ ...formValido, nombre: 'A', email: 'sin-arroba', username: 'con espacio',
      password: 'corta', confirmar: 'otra', sucursalId: '' }, true);
    assert.deepEqual(Object.keys(e).sort(), ['confirmar', 'email', 'nombre', 'password', 'sucursalId', 'username']);
  });

  test('la administradora no necesita sucursal; gerente y empleado sí', () => {
    assert.equal(validarUsuario({ ...formValido, rol: 'administrador', sucursalId: '' }, true).sucursalId, undefined);
    assert.ok(validarUsuario({ ...formValido, rol: 'gerente', sucursalId: '' }, true).sucursalId);
  });

  test('al editar no se piden usuario ni contraseña', () => {
    const edicion = { ...formValido, username: '', password: '', confirmar: '' };
    assert.deepEqual(validarUsuario(edicion, false), {});
    const cuerpo = aCuerpo(edicion, false);
    assert.equal(cuerpo.username, undefined);
    assert.equal(cuerpo.password, undefined);
  });

  test('el cuerpo va limpio: correo en minúsculas y sucursal como número', () => {
    const cuerpo = aCuerpo({ ...formValido, nombre: '  Paola Díaz ', email: 'Paola.Diaz@ModaDeLiz.mx' }, true);
    assert.deepEqual(cuerpo, {
      nombre: 'Paola Díaz', email: 'paola.diaz@modadeliz.mx', rol: 'empleado', sucursalId: 2,
      username: 'paola.diaz', password: 'secreta123',
    });
    assert.equal(aCuerpo({ ...formValido, rol: 'administrador' }, true).sucursalId, undefined);
  });

  test('sugiere el usuario a partir del nombre, sin acentos ni espacios', () => {
    assert.equal(sugerirUsername('Ana Sofía López Ruiz'), 'ana.sofia');
    assert.equal(sugerirUsername('  José  '), 'jose');
  });

  test('traduce los errores de la API a campos del formulario', () => {
    assert.ok(errorDeApi({ code: 'USUARIO_DUPLICADO' }).campos.username);
    assert.ok(errorDeApi({ code: 'SUCURSAL_REQUERIDA' }).campos.sucursalId);
    assert.equal(errorDeApi({ message: 'Sin conexión' }).general, 'Sin conexión');
  });
});

describe('WEB-04 · Usuarios en el repositorio simulado', () => {
  test('solo la administradora puede listar usuarios', async () => {
    assert.ok((await createMockRepository(admin).listUsuarios()).length > 0);
    await assert.rejects(createMockRepository(gerente).listUsuarios(), { status: 403 });
  });

  test('la lista no expone el usuario de Keycloak y se filtra por texto, rol, sucursal y estado', async () => {
    const lista = await createMockRepository(admin).listUsuarios();
    assert.ok(lista.every((u) => !('username' in u)));
    assert.ok(filtrarUsuarios(lista, { rol: 'gerente' }).every((u) => u.rol === 'gerente'));
    assert.ok(filtrarUsuarios(lista, { sucursalId: '1' }).every((u) => u.id_sucursal_asignada === 1));
    assert.ok(filtrarUsuarios(lista, { estado: 'inactivos' }).every((u) => !u.activo));
    assert.deepEqual(filtrarUsuarios(lista, { q: 'LÓPEZ'.toLowerCase() }).map((u) => u.nombre), ['Ana López']);
  });

  test('alta: crea la cuenta activa y no repite usuario ni correo', async () => {
    const repo = createMockRepository(admin);
    const nueva = await repo.crearUsuario(aCuerpo({ ...formValido, username: 'nueva.cuenta', email: 'nueva@modadeliz.mx' }, true));
    assert.equal(nueva.activo, true);
    assert.equal(nueva.id_sucursal_asignada, 2);
    await assert.rejects(
      repo.crearUsuario(aCuerpo({ ...formValido, username: 'NUEVA.CUENTA', email: 'otro@modadeliz.mx' }, true)),
      { status: 409, code: 'USUARIO_DUPLICADO' },
    );
    await assert.rejects(
      repo.crearUsuario(aCuerpo({ ...formValido, username: 'otra', email: 'nueva@modadeliz.mx' }, true)),
      { status: 409 },
    );
  });

  test('un gerente o empleado sin sucursal se rechaza', async () => {
    await assert.rejects(
      createMockRepository(admin).crearUsuario({ ...aCuerpo({ ...formValido, username: 'sin.suc', email: 'sin@x.mx' }, true), sucursalId: undefined }),
      { status: 400, code: 'SUCURSAL_REQUERIDA' },
    );
  });

  test('editar cambia rol y sucursal y conserva lo que no se envía', async () => {
    const repo = createMockRepository(admin);
    const u = await repo.getUsuario(10);
    const editado = await repo.actualizarUsuario(10, aCuerpo({ ...aFormulario(u), rol: 'gerente', sucursalId: '4' }, false));
    assert.equal(editado.rol, 'gerente');
    assert.equal(editado.id_sucursal_asignada, 4);
    assert.equal(editado.email, u.email);
  });

  test('desactivar y volver a activar; nadie se desactiva a sí mismo', async () => {
    const repo = createMockRepository(admin);
    assert.equal((await repo.cambiarActivoUsuario(11, false)).activo, false);
    assert.equal((await repo.cambiarActivoUsuario(11, true)).activo, true);
    await assert.rejects(repo.cambiarActivoUsuario(1, false), { status: 400, code: 'AUTODESACTIVACION' });
  });
});
