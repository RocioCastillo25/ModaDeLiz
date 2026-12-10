# Prueba en navegadores · 10 de diciembre de 2026

Lista N-01 a N-11 de la sección 6 de `docs/pruebas-aceptacion.md`.

- **Chrome y Edge:** prueba manual de RocioCastillo25.
- **Firefox 137.0.1:** la recorren los scripts de esta carpeta, que manejan un Firefox real por WebDriver BiDi (el protocolo que trae Firefox, sin instalar nada más). La web corre en modo demo (`npm --prefix web run dev -- --port 5180`). N-09 se repite con la API real (`docker compose up -d`, http://localhost:5173) y entra por Keycloak con la cuenta de prueba del realm.

| # | Firefox | Qué se vio |
|---|---|---|
| N-01 | ✅ | Administradora ve *Usuarios*; gerente no, y su cabecera dice Gerente Huauchinango |
| N-02 | ✅ | Las cuatro cifras abren `/traspasos?estado=accion`, `?estado=abiertos`, `/existencias?estado=bajo` y `?estado=agotado`, con el filtro elegido en la lista |
| N-03 | ✅ | Tabla y cuadrícula (4 tarjetas); buscar «jeans» deja 1 prenda; categoría «Vestidos» deja 1 |
| N-04 | ✅ | Guardar vacío marca los obligatorios; PNG con vista previa; la prenda se crea y abre su ficha |
| N-05 | ✅ | *Agotadas* deja 1 fila y *Stock bajo* 4; al volver de la ficha sigue `?estado=agotado` con el mismo filtro |
| N-06 | ✅ | Dos filas copiadas de Excel se pegan con Ctrl+V en *Código* y se guardan (6 → 8 y 0 → 3); la plantilla se descarga y el CSV se lee. Pegar se probó con la ventana visible: Firefox oculto no lee el portapapeles |
| N-07 | ✅ | #1: aprobar → en camino → recibido (con confirmación); el contador del menú baja de 4 a 3 |
| N-08 | ✅ | La campana abre con 1 aviso sin leer; *Marcar todas como leídas* lo deja en 0; el aviso lleva a `/traspasos/2` |
| N-09 | ✅ | Con la API real: los tres reportes y sus seis archivos (PDF empiezan con `%PDF`, Excel son `.xlsx` válidos); el PDF de stock bajo trae sus 7 renglones. En modo demo se baja CSV |
| N-10 | ✅ | Validación de los seis campos; alta de `prueba.firefox`; abre *Editar*; desactivar con *¿Desactivar? Sí* (activas 6 → 5) |
| N-11 | ✅ | A 1280 y 1024 px, las siete pantallas sin scroll horizontal ni elementos que salgan de su contenedor |

Archivos: `firefox-*.png` (capturas), `ff.mjs` y `helpers.mjs` (control de Firefox), `parte1.mjs` a `parte4.mjs`, `pegar.mjs`, `desactivar.mjs` y `n09-real.mjs`. Los scripts guardan capturas y descargas junto a ellos.
