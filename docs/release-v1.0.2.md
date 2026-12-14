# Release v1.0.2 · Fotos completas en la app

Guía para publicar la versión 1.0.2 y texto del release en GitHub. El detalle está en [`CHANGELOG.md`](../CHANGELOG.md).

Esta rama (`release/v1.0.2`) sale de `develop` con el PR #101 ya fusionado. Tiene la sección `[1.0.2]` del CHANGELOG y la versión `1.0.2` en `web/package.json`, `web/package-lock.json` y `api/package.json`. La app conserva la versión `1.0.0+1` que lleva el APK ya compilado; el APK se identifica por su hash.

## 1. Publicar (GitFlow)

1. Abrir el PR `release/v1.0.2` → `main`, con aprobación de otra persona. Fusionar con *merge commit*, no *squash*.
2. Etiqueta anotada `v1.0.2` sobre el commit de la fusión en `main`:
   ```
   git fetch origin
   git tag -a v1.0.2 origin/main -m "CheckLizz 1.0.2"
   git push origin v1.0.2
   ```
3. Release en GitHub con el texto de abajo, marcado como *Latest*.
4. Moni adjunta al release el APK con SHA-256 `7e4b1017c1221354db9e6ad27618aaea91a6e684c854df1e5de4cf2ace1f6ccc`. Antes de subirlo lo comprueba con `Get-FileHash .\<archivo>.apk -Algorithm SHA256`.
5. PR `main` → `develop` (merge commit) para que `develop` tenga el CHANGELOG y las versiones.
6. Lesly exporta las imágenes de Docker si aún no lo hizo (no cambian respecto a la 1.0.1) y se actualiza la USB con el APK nuevo.

## 2. Instalaciones que ya existían

No hay cambios en la base de datos ni en los contenedores. Basta con instalar el APK nuevo en el teléfono (`adb install -r <archivo>.apk` o desde el archivo descargado).

## 3. Texto del release en GitHub

Título: **CheckLizz 1.0.2 · 14 de diciembre de 2026**

> Corrección de la app móvil sobre la versión 1.0.1. La web, la API y los datos iniciales no cambian.
>
> - **Fotos completas en la app:** las fotos de las prendas se ven completas en la lista y en la ficha, sin recortes, como en la web (#101).
> - **APK de entrega:** el APK adjunto apunta a `192.168.137.1` (zona con cobertura de Windows). SHA-256 `7e4b1017c1221354db9e6ad27618aaea91a6e684c854df1e5de4cf2ace1f6ccc`.
>
> Versión anterior: [v1.0.1](https://github.com/RocioCastillo25/ModaDeLiz/releases/tag/v1.0.1).
