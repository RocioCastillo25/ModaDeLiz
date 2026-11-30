import { urlFoto } from '../api/fotos';

// Foto pequeña de la prenda; si no tiene foto, muestra la inicial de la descripción sobre rosa pastel.
export default function Miniatura({ prenda, className = '' }) {
  if (prenda.foto_url) {
    return <img src={urlFoto(prenda.foto_url)} alt="" className={`miniatura ${className}`} loading="lazy" />;
  }
  return (
    <span className={`miniatura sin-foto ${className}`} aria-hidden="true">
      {prenda.descripcion?.trim().charAt(0).toUpperCase() || '?'}
    </span>
  );
}
