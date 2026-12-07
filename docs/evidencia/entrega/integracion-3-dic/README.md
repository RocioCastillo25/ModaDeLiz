# Pruebas de integración · 3 de diciembre de 2026

Ejecutadas sobre `develop` (`24ad637`) en una PC con Windows 11 y 6 GB de RAM, con Docker Compose.

## Pruebas automáticas

| Parte | Resultado | Cómo se ejecutó | Salida |
|---|---|---|---|
| Web | 112 de 112 | `cd web && node --test --test-concurrency=1` | `pruebas-web.txt` |
| API | 120 de 120, ninguna omitida | Dentro de la imagen de la API, con una base temporal creada con `infra/postgres/init` | `pruebas-api.txt` |
| App | 253 de 253 | `cd mobile && flutter test --concurrency=1` | `pruebas-app.txt` |
| Compilación web | Correcta | `vite build` dentro de la imagen | `build-web.txt` |

## Carga (RNF-03)

30 usuarios simultáneos, 20 consultas cada uno (600 por corrida), solo lecturas, contra el sistema local. Se repartieron entre las sesiones de los tres usuarios de prueba. Script: `carga.js`.

| Corrida | Errores | Consultas por segundo | p50 | p95 | p99 | Máximo |
|---|---:|---:|---:|---:|---:|---:|
| 1 | 0 | 66 | 323 ms | 952 ms | 2899 ms | 3317 ms |
| 2 | 0 | 81 | 316 ms | 589 ms | 1245 ms | 1575 ms |

## Pruebas con el sistema completo

Los identificadores son los de `docs/pruebas-aceptacion.md`.

| ID | Estado | Qué se comprobó y qué falta |
|---|---|---|
| P-00 | Parcial | `/health` responde 200 tras reconstruir la API y la web. Falta levantar desde cero, sin volúmenes previos |
| P-01 | Cumple | Sin token: 401. Empleado en `GET /usuarios`: 403 |
| P-02 | No ejecutada | Dos ventas simultáneas de la última pieza |
| P-03 | Cumple | 120 pruebas, 0 omitidas (el documento todavía dice 115) |
| P-04 | No ejecutada | Flujo de traspaso y aviso en el sistema completo |
| P-05 | Parcial | Existencias en PDF y Excel desde la API, como administradora y gerente. Gerente en *más vendidos*: 403. Faltan stock bajo y más vendidos en archivo, y abrir los archivos |
| P-06 | Cumple | El respaldo automático del 2 de diciembre (10:00 p. m.) se restauró en una base temporal; coinciden las filas de prendas, inventario, traspasos y usuarios |
| P-07 | No ejecutada | Alta de prenda y carga en la web, y verla en la app |

## Permisos (RNF-05, RNF-07)

Respondieron 403: empleado en `POST /prendas`, `PUT /inventario`, `POST /usuarios` y los reportes; gerente en `/usuarios` y en *más vendidos*. Detalle en `carga-y-sistema.txt`; script: `humo.js`.

No se comprobó HTTPS: el entorno probado usa HTTP local.

## Pendiente de probar

- Pantallas de la web en el navegador, y Chrome, Edge y Firefox.
- La app en un teléfono contra la API real.
