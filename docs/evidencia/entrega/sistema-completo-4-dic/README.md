# Pruebas con el sistema completo · 4 de diciembre de 2026

Ejecutadas con `docker compose` (PostgreSQL, Keycloak, API, web y respaldo) sobre la rama `docs/cierre-v1`. La web del contenedor se construyó antes del rediseño de la barra de *Carga inicial*; la carga funciona igual. Las salidas están en `resultados.txt`.

| ID | Resultado | Qué se comprobó |
|---|---|---|
| P-02 | Cumple | Tres rondas de dos ventas simultáneas de la última pieza: siempre una da 201 y la otra 409; la existencia queda en 0 |
| P-04 | Cumple | Huauchinango pide a Zacatlán; aprueba y envía el gerente del origen, recibe el destino. El inventario se mueve (3→2 y 6→7). Quien solicitó recibe los avisos de *aprobado* y *en camino*; el origen ve la solicitud en la campana de la web; el empleado no ve los avisos ni el traspaso. Se rechazan: aprobar quien solicitó, enviar el destino y recibir el origen |
| P-05 | Cumple | Los tres reportes en PDF y Excel como administradora; existencias y stock bajo como gerente (solo su sucursal); *más vendidos* da 403 al gerente. Los Excel se abrieron y los PDF están completos |
| P-07 | Parcial | Alta de prenda con foto y carga por CSV en la web. La prenda, la foto y las existencias se consultan como empleado por las mismas rutas de la app (escaneo por código). Falta verlo en un teléfono |
| P-08 | Cumple | La administradora creó *gerente.zacatlan* en la web; entra en Keycloak y solo ve Zacatlán, sin el menú *Administración* |

## Cómo repetirlas

Desde esta carpeta, con `docker compose up -d` y las dependencias de la API instaladas:

```
node p02.js
node p04.js
node p05.js && node abrir.js
node p07.js
```

`p04.js` usa la cuenta `gerente.zacatlan` que crea P-08. Su contraseña no se guarda en el repositorio: va en un JSON local `{ "gerente.zacatlan": "..." }` indicado en la variable `CREDENCIALES_EXTRA`. Las demás contraseñas se leen de `infra/keycloak/realm-checklizz.json`.

Las pruebas modifican los datos de la base local: P-02 registra 3 ventas del suéter G Gris de Huauchinango y deja su existencia en 1; P-04 crea el traspaso #1; P-07 crea la prenda `7501000000059`; P-08 crea el usuario `gerente.zacatlan`.

## Lo que no cubre

- La app en un teléfono contra la API real (P-07 y el aviso push de P-04, que llega con los PR #66 y #67).
- P-00 desde cero (`docker compose down -v` borra la base local).
- En P-07 la foto y el CSV se adjuntaron a los campos de archivo de la página desde el navegador automatizado, no desde el explorador de archivos.
