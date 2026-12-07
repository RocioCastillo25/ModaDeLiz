// PATRON ADAPTER: habla con Firebase Cloud Messaging (API HTTP v1). El resto de la API
// solo conoce `enviar(token, { titulo, texto, datos })`.
// Se firma con `jose`, que la API ya usa, para no agregar el SDK de Firebase.
const { importPKCS8, SignJWT } = require('jose');

const URL_TOKEN = 'https://oauth2.googleapis.com/token';
const ALCANCE = 'https://www.googleapis.com/auth/firebase.messaging';
const ESPERA_MS = 10_000;

/**
 * Lee la cuenta de servicio de una variable de entorno: el JSON tal cual o en base64.
 * Devuelve null si falta o no sirve; nunca escribe su contenido en la consola.
 */
function leerCredenciales(valor) {
  const texto = (valor || '').trim();
  if (!texto) return null;
  try {
    const json = JSON.parse(texto.startsWith('{') ? texto : Buffer.from(texto, 'base64').toString('utf8'));
    return json.project_id && json.client_email && json.private_key ? json : null;
  } catch {
    return null;
  }
}

function crearClienteFcm({ credenciales, fetchFn = fetch }) {
  const urlEnvio = `https://fcm.googleapis.com/v1/projects/${credenciales.project_id}/messages:send`;
  let acceso = null; // { token, venceEn }

  async function tokenDeAcceso() {
    if (acceso && Date.now() < acceso.venceEn) return acceso.token;

    const llave = await importPKCS8(credenciales.private_key, 'RS256');
    const assertion = await new SignJWT({ scope: ALCANCE })
      .setProtectedHeader({ alg: 'RS256', typ: 'JWT' })
      .setIssuer(credenciales.client_email)
      .setAudience(URL_TOKEN)
      .setIssuedAt()
      .setExpirationTime('1h')
      .sign(llave);

    const r = await fetchFn(URL_TOKEN, {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion }).toString(),
      signal: AbortSignal.timeout(ESPERA_MS),
    });
    if (!r.ok) throw new Error(`Google rechazo las credenciales de envio (${r.status})`);
    const { access_token: token, expires_in: segundos } = await r.json();
    acceso = { token, venceEn: Date.now() + (segundos - 60) * 1000 };
    return token;
  }

  return {
    /** Devuelve 'ENVIADO', 'TOKEN_INVALIDO' (hay que darlo de baja) o 'ERROR'. */
    async enviar(token, { titulo, texto, datos }) {
      try {
        const r = await fetchFn(urlEnvio, {
          method: 'POST',
          headers: { Authorization: `Bearer ${await tokenDeAcceso()}`, 'Content-Type': 'application/json' },
          body: JSON.stringify({
            message: {
              token,
              notification: { title: titulo, body: texto },
              data: Object.fromEntries(Object.entries(datos).map(([k, v]) => [k, String(v)])),
            },
          }),
          signal: AbortSignal.timeout(ESPERA_MS),
        });
        if (r.ok) return 'ENVIADO';

        const cuerpo = await r.json().catch(() => ({}));
        if (cuerpo.error?.details?.some((d) => d.errorCode === 'UNREGISTERED')) return 'TOKEN_INVALIDO';
        console.error(`Push no enviado: Firebase respondio ${r.status}`);
        return 'ERROR';
      } catch (e) {
        console.error(`Push no enviado: ${e.message}`);
        return 'ERROR';
      }
    },
  };
}

module.exports = { leerCredenciales, crearClienteFcm };
