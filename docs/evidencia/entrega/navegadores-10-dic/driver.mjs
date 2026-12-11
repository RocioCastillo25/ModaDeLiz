// Elige el navegador con la variable NAVEGADOR: firefox (por omisión), chrome o edge.
import { launch as ff } from './ff.mjs';
import { launch as cdp } from './cdp.mjs';
export const launch = (o) => (['chrome', 'edge'].includes(process.env.NAVEGADOR) ? cdp(o) : ff(o));
