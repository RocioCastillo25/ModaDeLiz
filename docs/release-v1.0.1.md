# Release v1.0.1 · Fotos de prendas y corrección de seguridad

Guía para publicar la versión 1.0.1 y texto del release en GitHub. El detalle está en [`CHANGELOG.md`](../CHANGELOG.md).

Esta rama (`release/v1.0.1`) sale de `develop` con los PRs #96 a #99 ya fusionados. Tiene la sección `[1.0.1]` del CHANGELOG y la versión `1.0.1` en `web/package.json`, `web/package-lock.json` y `api/package.json`. La app móvil no cambia: sigue en `1.0.0+1` y se usa el mismo APK de la v1.0.0.

## 1. Publicar (GitFlow)

1. Abrir el PR `release/v1.0.1` → `main`, con aprobación de otra persona. Fusionar con *merge commit*, no *squash*.
2. Etiqueta anotada `v1.0.1` sobre el commit de la fusión en `main`:
   ```
   git fetch origin
   git tag -a v1.0.1 origin/main -m "CheckLizz 1.0.1"
   git push origin v1.0.1
   ```
3. Release en GitHub con el texto de abajo, marcado como *Latest*. Adjuntar el mismo APK de la v1.0.0.
4. PR `main` → `develop` (merge commit) para que `develop` tenga el CHANGELOG y las versiones.
5. Avisar a Lesly para que exporte de nuevo las imágenes de Docker (la de la API ya trae las fotos) y actualizar la USB.

## 2. Instalaciones que ya existían

Los datos iniciales solo se cargan al crear el volumen de PostgreSQL. Hay dos opciones:

- **Desde cero** (borra todos los datos): `docker compose down -v` y `docker compose up -d --build`.
- **Conservar los datos:** reconstruir la API (`docker compose up -d --build api`) y asignar las fotos solo a las prendas de ejemplo que no tengan una:

  ```
  docker exec -i checklizz-postgres psql -U checklizz -d checklizz <<'SQL'
  UPDATE prendas SET foto_url = '/uploads/prendas/inicial-1-blusa.png'   WHERE codigo_barras = '7501000000011' AND foto_url IS NULL;
  UPDATE prendas SET foto_url = '/uploads/prendas/inicial-2-jeans.png'   WHERE codigo_barras = '7501000000028' AND foto_url IS NULL;
  UPDATE prendas SET foto_url = '/uploads/prendas/inicial-3-vestido.png' WHERE codigo_barras = '7501000000035' AND foto_url IS NULL;
  UPDATE prendas SET foto_url = '/uploads/prendas/inicial-4-sueter.png'  WHERE codigo_barras = '7501000000042' AND foto_url IS NULL;
  SQL
  ```

## 3. Texto del release en GitHub

Título: **CheckLizz 1.0.1 · 14 de diciembre de 2026**

> Corrección sobre la versión de entrega 1.0.0. La app móvil no cambia: se usa el mismo APK.
>
> - **Fotos de las prendas de ejemplo:** en una instalación nueva, la web y la app ya muestran la foto de la blusa, los jeans, el vestido y el suéter, sin subirlas a mano (#99).
> - **Seguridad de la web:** `react-router-dom` actualizado a 7.18.7 por avisos de severidad alta; `npm audit` queda en 0 vulnerabilidades (#97).
> - **Documentación:** hash y dirección del APK de entrega (`192.168.137.1`, zona con cobertura de Windows) (#98) y cartel del proyecto (#96).
>
> **Actualizar una instalación que ya existía:** ver `docs/release-v1.0.1.md`, sección 2.
>
> Versión anterior: [v1.0.0](https://github.com/RocioCastillo25/ModaDeLiz/releases/tag/v1.0.0).
