// Fotos de prendas: reglas de la subida (las mismas que api/src/domain/fotos.js) y URL para mostrarlas.
import { config } from '../config.js';

export const TIPOS_FOTO = ['image/jpeg', 'image/png', 'image/webp'];
export const TAMANO_MAXIMO_FOTO = 5 * 1024 * 1024; // 5 MB

/** Devuelve un mensaje de error si el archivo no se puede subir, o null si está bien. */
export function validarFoto(archivo) {
  if (!TIPOS_FOTO.includes(archivo.type)) return 'Elige una imagen JPG, PNG o WebP.';
  if (archivo.size > TAMANO_MAXIMO_FOTO) return 'La imagen pesa más de 5 MB. Elige una más ligera.';
  return null;
}

/**
 * Las fotos subidas llegan como ruta de la API (/uploads/prendas/…) y la web corre en otro origen,
 * así que se completan con el origen de la API. Las URLs completas y las blob: se dejan igual.
 */
export function urlFoto(fotoUrl) {
  if (!fotoUrl) return null;
  if (fotoUrl.startsWith('/uploads/')) return `${new URL(config.apiUrl).origin}${fotoUrl}`;
  return fotoUrl;
}
