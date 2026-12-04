// Cliente de Firebase Cloud Messaging: sin red. Se firma con una llave generada aqui y se
// sustituye `fetch`. No necesita base de datos.
const { test, before, describe } = require('node:test');
const assert = require('node:assert/strict');
const { generateKeyPairSync, createPublicKey } = require('node:crypto');
const { jwtVerify } = require('jose');
const { leerCredenciales, crearClienteFcm } = require('../src/services/fcmCliente');

let credenciales;
let llavePublica;

before(() => {
  const { privateKey, publicKey } = generateKeyPairSync('rsa', {
    modulusLength: 2048,
    privateKeyEncoding: { type: 'pkcs8', format: 'pem' },
    publicKeyEncoding: { type: 'spki', format: 'pem' },
  });
  credenciales = {
    project_id: 'proyecto-de-prueba',
    client_email: 'envios@proyecto-de-prueba.iam.gserviceaccount.com',
    private_key: privateKey,
  };
  llavePublica = createPublicKey(publicKey);
});

const respuesta = (status, cuerpo) => ({ ok: status >= 200 && status < 300, status, json: async () => cuerpo });

/** `fetch` falso: contesta el token de acceso y despues lo que diga `envio`. */
function fetchFalso(envio = () => respuesta(200, { name: 'projects/x/messages/1' })) {
  const llamadas = [];
  const fn = async (url, opciones) => {
    llamadas.push({ url, opciones });
    if (url === 'https://oauth2.googleapis.com/token') return respuesta(200, { access_token: 'acceso-1', expires_in: 3600 });
    return envio();
  };
  fn.llamadas = llamadas;
  return fn;
}

const mensaje = { titulo: 'Traspaso #5', texto: 'Tu solicitud fue aprobada', datos: { idTraspaso: 5, idNotificacion: 9 } };

describe('leerCredenciales', () => {
  test('sin variable no hay credenciales', () => {
    assert.equal(leerCredenciales(undefined), null);
    assert.equal(leerCredenciales('   '), null);
  });

  test('acepta el JSON tal cual o en base64', () => {
    const json = JSON.stringify(credenciales);
    assert.equal(leerCredenciales(json).project_id, 'proyecto-de-prueba');
    assert.equal(leerCredenciales(Buffer.from(json).toString('base64')).project_id, 'proyecto-de-prueba');
  });

  test('un valor ilegible o incompleto no rompe: queda sin credenciales', () => {
    assert.equal(leerCredenciales('no es json'), null);
    assert.equal(leerCredenciales('{"project_id":"x"}'), null);
  });
});

describe('enviar', () => {
  test('pide el token con un JWT firmado y envia el mensaje al proyecto', async () => {
    const fetchFn = fetchFalso();
    const cliente = crearClienteFcm({ credenciales, fetchFn });

    assert.equal(await cliente.enviar('telefono-1', mensaje), 'ENVIADO');

    const [pedirToken, envio] = fetchFn.llamadas;
    const cuerpoToken = new URLSearchParams(pedirToken.opciones.body);
    assert.equal(cuerpoToken.get('grant_type'), 'urn:ietf:params:oauth:grant-type:jwt-bearer');
    const { payload } = await jwtVerify(cuerpoToken.get('assertion'), llavePublica, {
      issuer: credenciales.client_email,
      audience: 'https://oauth2.googleapis.com/token',
    });
    assert.equal(payload.scope, 'https://www.googleapis.com/auth/firebase.messaging');

    assert.equal(envio.url, 'https://fcm.googleapis.com/v1/projects/proyecto-de-prueba/messages:send');
    assert.equal(envio.opciones.headers.Authorization, 'Bearer acceso-1');
    assert.deepEqual(JSON.parse(envio.opciones.body), {
      message: {
        token: 'telefono-1',
        notification: { title: 'Traspaso #5', body: 'Tu solicitud fue aprobada' },
        // FCM solo admite texto en `data`
        data: { idTraspaso: '5', idNotificacion: '9' },
      },
    });
  });

  test('reutiliza el token de acceso entre envios', async () => {
    const fetchFn = fetchFalso();
    const cliente = crearClienteFcm({ credenciales, fetchFn });
    await cliente.enviar('a', mensaje);
    await cliente.enviar('b', mensaje);
    assert.equal(fetchFn.llamadas.filter((l) => l.url.includes('oauth2')).length, 1);
  });

  test('un telefono dado de baja en Firebase se reporta como token invalido', async () => {
    const fetchFn = fetchFalso(() => respuesta(404, { error: { details: [{ errorCode: 'UNREGISTERED' }] } }));
    const cliente = crearClienteFcm({ credenciales, fetchFn });
    assert.equal(await cliente.enviar('viejo', mensaje), 'TOKEN_INVALIDO');
  });

  test('cualquier otro fallo es ERROR y no se da de baja el telefono', async () => {
    for (const envio of [() => respuesta(500, {}), () => respuesta(400, {}), () => { throw new Error('sin red'); }]) {
      const cliente = crearClienteFcm({ credenciales, fetchFn: fetchFalso(envio) });
      assert.equal(await cliente.enviar('a', mensaje), 'ERROR');
    }
  });
});
