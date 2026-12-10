# Prueba en navegadores · 10 de diciembre de 2026

Lista N-01 a N-11 de la sección 6 de `docs/pruebas-aceptacion.md`, en tres navegadores:

| Navegador | Versión | Cómo se probó |
|---|---|---|
| Chrome | 158.0.8127.108 | A mano (RocioCastillo25) y con los scripts de esta carpeta |
| Edge | 158.0.4370.61 | A mano (RocioCastillo25) y con los scripts de esta carpeta |
| Firefox | 137.0.1 | Con los scripts de esta carpeta |

Los scripts usan el protocolo que trae cada navegador, sin instalar nada más: WebDriver BiDi en Firefox (`ff.mjs`) y DevTools en Chrome y Edge (`cdp.mjs`). Cada corrida abre un perfil temporal y limpio. La web corre en modo demo (`npm --prefix web run dev -- --port 5180`). N-09 se repite con la API real (`docker compose up -d`, http://localhost:5173) y entra por Keycloak con la cuenta de prueba del realm.

```powershell
$env:NAVEGADOR = "edge"   # firefox (por omisión), chrome o edge
node parte1.mjs; node parte2.mjs; node parte3.mjs; node parte4.mjs; node desactivar.mjs
$env:VISIBLE = "1"; node pegar.mjs        # Ctrl+V real: antes poner dos filas en el portapapeles
node n09-real.mjs ..\..\..\..\infra\keycloak\realm-checklizz.json
```

## Resultado

Los tres navegadores dieron el mismo resultado en cada revisión.

| # | Chrome | Edge | Firefox | Qué se vio |
|---|---|---|---|---|
| N-01 | ✅ | ✅ | ✅ | La administradora ve *Usuarios*; el gerente no, y su cabecera dice Gerente Huauchinango |
| N-02 | ✅ | ✅ | ✅ | Las cuatro cifras abren `/traspasos?estado=accion`, `?estado=abiertos`, `/existencias?estado=bajo` y `?estado=agotado`, con el filtro elegido en la lista |
| N-03 | ✅ | ✅ | ✅ | Tabla y cuadrícula (4 tarjetas); buscar «jeans» deja 1 prenda; la categoría «Vestidos» deja 1 |
| N-04 | ✅ | ✅ | ✅ | Guardar vacío marca los obligatorios; el PNG se ve en la vista previa; la prenda se crea y abre su ficha |
| N-05 | ✅ | ✅ | ✅ | *Agotadas* deja 1 fila y *Stock bajo* 4; al volver de la ficha se conservan `?estado=agotado` y el filtro |
| N-06 | ✅ | ✅ | ✅ | Dos filas copiadas de Excel se pegan con Ctrl+V en *Código* y se guardan (6 → 8 y 0 → 3); la plantilla se descarga y el CSV se lee |
| N-07 | ✅ | ✅ | ✅ | #1: aprobar → en camino → recibido (con confirmación); el contador del menú baja de 4 a 3 |
| N-08 | ✅ | ✅ | ✅ | La campana abre con 1 aviso sin leer; *Marcar todas como leídas* lo deja en 0; el aviso lleva a `/traspasos/2` |
| N-09 | ✅ | ✅ | ✅ | Con la API real, los tres reportes y sus seis archivos son válidos: los PDF empiezan con `%PDF` y los Excel son `.xlsx`. El PDF de stock bajo trae sus 7 renglones. En modo demo se baja CSV |
| N-10 | ✅ | ✅ | ✅ | Validación de los seis campos; alta de `prueba.firefox`; abre *Editar*; desactivar con *¿Desactivar? Sí* (activas 6 → 5) |
| N-11 | ✅ | ✅ | ✅ | A 1280 y 1024 px, las siete pantallas sin scroll horizontal ni elementos que salgan de su contenedor |

Notas:
- En Firefox, pegar solo funciona con la ventana visible porque, oculto, no lee el portapapeles. En Chrome y Edge funciona de las dos formas.
- Las pruebas de N-09 con la API real solo leen datos: no cambian la base.

Archivos:
- `chrome-*.png`, `edge-*.png` y `firefox-*.png`: capturas.
- `driver.mjs`: elige el navegador.
- `ff.mjs`, `cdp.mjs` y `helpers.mjs`: control de los navegadores.
- `parte1.mjs` a `parte4.mjs`, `pegar.mjs`, `desactivar.mjs` y `n09-real.mjs`: las revisiones.
