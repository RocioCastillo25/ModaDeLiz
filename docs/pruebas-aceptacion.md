# Pruebas de aceptación por requerimiento · CheckLizz

| | |
|---|---|
| Versión del sistema | `v1.0.0` (candidata, `develop` al 6 de diciembre de 2026, `a3f7e21`) |
| Fecha de ejecución | 4 de diciembre de 2026 (la primera corrida fue el 27 de noviembre, con `v0.1.0`). Pruebas de integración con Docker: 3 de diciembre, sobre `develop` `24ad637` (PR #69), y 4 de diciembre (P-02, P-04, P-05, P-07, P-08) |
| Responsable | Integrante 4 (RocioCastillo25) · proceso y documentación |
| Evidencia | `docs/evidencia/entrega/` (salidas de pruebas) · `entrega/integracion-3-dic/` y `entrega/sistema-completo-4-dic/` (sistema completo) · `sprint-1/` y `sprint-2/` (app) · `sprint-3/web/` y `sprint-4/web/` (web) |

## Cómo leer este documento

Cada requerimiento tiene un **criterio de aceptación** (qué debe pasar para darlo por bueno), el **tipo de prueba** con que se verificó y el **resultado**:

| Resultado | Significado |
|---|---|
| ✅ Aceptada | Se probó y cumple el criterio |
| 🟡 Parcial | Cumple en la API o en un cliente, falta otra parte, o falta la prueba en el sistema completo |
| 🔵 En revisión | El código está hecho, pero su Pull Request todavía no entra a `develop` |
| ⏳ Pendiente | Todavía no se puede probar |

Los identificadores (`MOV-xx`, `WEB-xx`, `RF-xx`, `RNF-xx`) son los que usan el contrato `docs/openapi.yaml` y el código. Los requerimientos de la base (inicio de sesión, roles) se identifican con su historia de usuario (`US-S1-xx`). Las funciones sin identificador oficial llevan «—».

Las pruebas de la web usan el **repositorio simulado** (`mockRepository.js`), que replica las reglas de la API: permisos por rol y sucursal, transiciones de traspasos, código de barras y usuario únicos y cantidades no negativas. Por eso una función web marcada ✅ cumple sus reglas en la web; lo que depende del servidor real (Keycloak, base de datos, archivos PDF y Excel) se confirma en la sección *Pruebas con el sistema completo*.

## Resumen de pruebas automáticas

| Componente | Comando | Pruebas | Resultado | Evidencia |
|---|---|---|---|---|
| Página web | `cd web && npm test` | 120 (24 grupos) | **120 pasan**, 0 fallan (6 dic) | `evidencia/entrega/pruebas-web-6-dic.txt` |
| Página web (compilación) | `cd web && npm run build` | — | Compila sin errores | `evidencia/entrega/build-web.txt` |
| API | `cd api && npm test` con PostgreSQL | 120 | **120 pasan**, 0 fallan, 0 omitidas | `evidencia/entrega/integracion-3-dic/pruebas-api.txt` |
| App móvil | `cd mobile && flutter test` | 488 (8 dic) | **488 pasan** con Flutter 3.47.2; `flutter analyze` sin ningún aviso (con la corrección de la venta, PR #79). El 6 de dic eran 457 · `pruebas-app-6-dic.txt` | `evidencia/entrega/pruebas-app-8-dic.txt` |

> Las pruebas de servicios de la API (traspasos, notificaciones, reportes, fotos, historial) necesitan PostgreSQL y se omiten solas sin base de datos. El 3 de diciembre se corrieron dentro de la imagen de la API con una base temporal creada con `infra/postgres/init`: pasaron las 120, ninguna omitida (P-03). Las cifras de la API son del 3 de diciembre; no incluyen los PR #67, #70 y #71, que agregan sus propias pruebas.
>
> Avance desde el 27 de noviembre: la web pasó de 19 a 120 pruebas y la app de 191 a 488.

---

## 1. Base del sistema: acceso, sesión y roles

| ID | Requerimiento | Criterio de aceptación | Tipo de prueba | Resultado | Evidencia |
|---|---|---|---|---|---|
| US-S1-02 | Inicio de sesión | Con usuario y contraseña válidos entra a la pantalla principal; con campos vacíos o datos incorrectos muestra un mensaje claro y no entra | Automática (Flutter) + manual en teléfono | ✅ Aceptada | `sprint-1/01`, `02`, `03-*.png` |
| US-S1-02 | Cuenta desactivada | Una cuenta desactivada no puede entrar aunque la contraseña sea correcta | Automática + manual | ✅ Aceptada | `sprint-1/06-cuenta-desactivada.png` |
| US-S1-02 | Sin conexión | Sin red, la app avisa en lugar de quedarse cargando | Manual en teléfono | ✅ Aceptada | `sprint-1/07-sin-conexion.png` |
| US-S1-03 | Cierre de sesión | Al cerrar sesión se borra el token y vuelve al inicio | Automática (Flutter) | ✅ Aceptada | `sprint-1/pruebas-flutter.txt` |
| US-S1-04 | Sesión persistente y expiración | Al reabrir la app sigue la sesión; al vencer el token se renueva sola o pide entrar de nuevo | Automática (Flutter): renovación con una sola petición para varias llamadas | ✅ Aceptada | `sprint-2/pruebas-flutter.txt`, PR #46 |
| US-S1-05 | Pantalla principal por rol | Empleado y gerente ven su nombre, rol y sucursal; la administradora recibe el aviso de usar la web | Automática + manual | ✅ Aceptada | `sprint-1/04-*.png`, `05-aviso-administrador.png` |
| — | Menú de la web según el rol | La administradora ve la sección *Administración*; el gerente no; un empleado que entra a la web recibe el aviso de usar la app | Manual (modo demo) | ✅ Aceptada | `sprint-4/web/01`, `02-inicio-*.jpg`, PR #52, #57 |
| — | Permisos verificados en la API | Una petición sin token responde 401; con un rol sin permiso, 403, aunque el botón esté oculto en la interfaz | Revisión de código + sistema completo | ✅ Aceptada | P-01: sin token, 401; empleado y gerente reciben 403 en usuarios, alta de prendas, carga y reportes no permitidos · `evidencia/entrega/integracion-3-dic/carga-y-sistema.txt` |

## 2. App móvil

| ID | Requerimiento | Criterio de aceptación | Tipo de prueba | Resultado | Evidencia |
|---|---|---|---|---|---|
| MOV-01 | Búsqueda universal | Busca por texto, talla, color y sucursal; muestra estados de cargando, sin resultados y error | Automática (Flutter) + manual | ✅ Aceptada | `sprint-2/01` a `05-*.png`, PR #46 |
| MOV-02 | Ficha de prenda con existencias | Muestra la existencia en las 5 sucursales, destaca la propia y marca agotado o bajo con ícono y texto | Automática (Flutter) + manual | ✅ Aceptada | `sprint-2/06`, `07-*.png`, PR #46 |
| MOV-03 | Escaneo de código de barras | Al escanear una etiqueta abre la ficha; un código desconocido muestra un aviso; sin permiso de cámara se ofrece la búsqueda manual | Automática (Flutter) + manual con cámara real | ✅ Aceptada | `sprint-2/16` a `25-escaner-*`, PR #49 |
| MOV-04 | Descuento de stock por venta | El empleado descuenta piezas solo de su sucursal; la existencia nunca queda negativa; un doble toque no descuenta dos veces | Automática (Flutter) + manual + sistema completo | ✅ Aceptada | `sprint-2/09` a `15-*.png`, PR #49; venta simultánea con la base real (P-02) · `evidencia/entrega/sistema-completo-4-dic/resultados.txt` |
| MOV-05 | Solicitud de traspasos desde la app | El empleado pide piezas a otra sucursal y ve el estado de su solicitud | Automática (Flutter) + manual con la API real | ✅ Aceptada en la app | PR #66: solicitud, «Mis solicitudes», detalle y avisos probados con datos de ejemplo · `evidencia/sprint-3/`. El 8 dic, en un teléfono con la API real: traspaso #1 de Ahuazotepec a Huauchinango en estado Solicitado y, al aprobarlo, el aviso «Tu solicitud de traspaso #1 fue aprobada» · `evidencia/sprint-4-movil/entrega-android.md`. Falta ver ese traspaso en la pantalla de la web (la API ya lo entrega a la administradora). La entrega usa solo avisos dentro de la app; el push queda aplazado |

## 3. Página web

| ID | Requerimiento | Criterio de aceptación | Tipo de prueba | Resultado | Evidencia |
|---|---|---|---|---|---|
| WEB-01 | Catálogo y existencias | La lista muestra solo prendas activas con su existencia total; busca por texto, talla, color y sucursal; la ficha trae la existencia de cada sucursal | Automática | ✅ Aceptada | `pruebas-web.txt` (WEB-01) · PR #38, #53 |
| WEB-01 | Permisos por sucursal | La administradora ve las 5 sucursales; el gerente solo la suya y recibe 403 si pide otra | Automática | ✅ Aceptada | `pruebas-web.txt` (WEB-01) |
| WEB-01 | Alta y edición de prendas con foto | El formulario rechaza datos incompletos antes de enviar; un código de barras repetido responde 409; editar no cambia el código; la foto se sube como imagen | Automática + manual | ✅ Aceptada | `pruebas-web.txt` (Alta y edición) · PR #39, #40, #53 |
| WEB-02 | Carga inicial por filas | En modo *Sumar* la cantidad se suma a la existencia; en *Reemplazar* queda fija (admite 0); cada fila inválida explica su problema; un código inexistente no detiene las demás filas | Automática | ✅ Aceptada | `pruebas-web.txt` (WEB-02) · PR #41, #42 |
| WEB-02 | Carga inicial por CSV | Lee CSV con o sin encabezado, con coma, punto y coma o tabuladores (pegado de Excel), comillas y acentos; la sucursal puede venir por nombre o número; la plantilla descargable se vuelve a leer sin errores | Automática | ✅ Aceptada | `pruebas-web.txt` (WEB-02) · PR #42 |
| WEB-02 | Gerente limitado a su sucursal | Un gerente no puede cargar a otra sucursal: la página lo avisa y la API responde 403 | Automática | ✅ Aceptada | `pruebas-web.txt` |
| WEB-03 / RF-11 | Traspasos en la web | Aprobar o rechazar: gerente del origen o del destino, o administradora, nunca quien solicitó; *en camino* lo marca el origen y *recibido* el destino; rechazar y recibir piden confirmación; al recibir se mueve el inventario | Automática + manual (modo demo) | ✅ Aceptada | `pruebas-web.txt` (Acciones según el rol, Traspasos en datos simulados), `sprint-3/web/01` a `04-*.jpg` · PR #54, #57 |
| WEB-04 | Stock bajo y agotadas | *Stock bajo* y *Agotadas* son filtros distintos; una existencia en o por debajo del umbral de la prenda cuenta como baja; el filtro se conserva en la dirección | Automática + manual | ✅ Aceptada | `pruebas-web.txt` (Existencias, Resumen de stock bajo), `sprint-4/web/04-*.jpg` · PR #60 |
| WEB-05 / RF-15 | Reporte de existencias | La administradora ve todas las sucursales y el gerente la suya; se descarga en PDF y Excel con los mismos filtros | Automática (reglas y descarga) + manual + sistema completo | ✅ Aceptada | `sprint-4/web/06-*.jpg` · PR #56; archivos reales abiertos (P-05) · `evidencia/entrega/sistema-completo-4-dic/resultados.txt` |
| RF-14 | Más vendidos en la web | Solo la administradora lo ve, con periodo y número de prendas | Automática + manual + sistema completo | ✅ Aceptada | `pruebas-web.txt` (Qué reportes ve cada rol, Periodo), `sprint-4/web/07-*.jpg`; P-05 · `evidencia/entrega/sistema-completo-4-dic/resultados.txt` |
| RF-13 | Reporte y alerta de stock bajo | El reporte lista las existencias en o por debajo del umbral; la barra superior avisa cuántas hay | Automática + manual | 🟡 Parcial | `sprint-4/web/08-*.jpg`; la alerta cuenta las agotadas dentro de «stock bajo» (ver *Hallazgos*) |
| RF-07 | Avisos de traspasos en la web | La campana muestra los avisos sin leer de quien inició sesión; cada aviso lleva a su traspaso; se marcan uno o todos como leídos; un aviso ajeno responde 404 | Automática + manual (modo demo) | ✅ Aceptada | `pruebas-web.txt` (Avisos), `sprint-3/web/05-avisos-campana.jpg` · PR #59 |
| — | Gestión de usuarios | Solo la administradora entra; usuario y correo únicos; la sucursal es obligatoria para gerente y empleado; la administradora no puede desactivar su propia cuenta | Automática + manual | ✅ Aceptada | `pruebas-web.txt` (Usuarios), `sprint-4/web/09`, `10-*.jpg` · PR #58 |
| — | Historial de movimientos (auditoría) | Cada existencia muestra altas, ventas, traspasos y ajustes con quién y cuándo; el historial termina en la cantidad actual | Automática + manual | ✅ Aceptada | `pruebas-web.txt` (Historial), `sprint-4/web/05-*.jpg` · PR #61 |
| — | Página de inicio | Cifras de traspasos por atender, en curso, stock bajo y agotadas; cada cifra abre su pantalla con el filtro puesto | Automática + manual | ✅ Aceptada | `pruebas-web.txt` (Inicio), `sprint-4/web/01`, `02-*.jpg` · PR #62 |
| — | Navegadores | La web funciona igual en Chrome, Edge y Firefox (ver lista de la sección 6) | Manual (Chrome, Edge) + scripts en los tres navegadores | ✅ Aceptada | Sección 6 · `evidencia/entrega/navegadores-10-dic/` |

## 4. API: traspasos, notificaciones y reportes

| ID | Requerimiento | Criterio de aceptación | Tipo de prueba | Resultado | Evidencia |
|---|---|---|---|---|---|
| RF-06 | Solicitud de traspasos | No se piden más piezas de las que tiene el origen; los estados siguen `SOLICITADO → APROBADO/RECHAZADO → EN_CAMINO → RECIBIDO`; al recibir se mueve el stock | Automática con BD ✔ (P-03) + sistema completo | ✅ Aceptada | `evidencia/entrega/integracion-3-dic/pruebas-api.txt`; flujo completo con stock movido y permisos por paso (P-04) · `evidencia/entrega/sistema-completo-4-dic/resultados.txt` |
| RF-07 | Notificaciones | Quien solicitó recibe aviso en cada cambio de estado; cada usuario solo ve y marca los suyos | Automática con BD ✔ (P-03) + sistema completo | ✅ Aceptada | P-04: quien solicitó recibe *aprobado* y *en camino*; el origen ve la solicitud en la campana; el empleado no ve avisos ajenos · `evidencia/entrega/sistema-completo-4-dic/resultados.txt`. El servidor ya puede enviar push (#67), pero la entrega usa solo avisos dentro de la app |
| RF-13 | Stock bajo | El reporte lista las prendas en o por debajo del umbral | Automática: dominio y servicio con BD ✔ + sistema completo | ✅ Aceptada | `evidencia/entrega/integracion-3-dic/pruebas-api.txt`; en el sistema completo la administradora obtiene 6 renglones y el gerente 3 (solo su sucursal) · `carga-y-sistema.txt` |
| RF-14 | Más vendidos | Solo la administradora consulta las prendas más vendidas por sucursal y periodo | Automática con BD ✔ + sistema completo | ✅ Aceptada | La administradora recibe 200; gerente y empleado, 403 · `evidencia/entrega/integracion-3-dic/carga-y-sistema.txt` |
| RF-15 | Reporte de existencias | Se descarga en PDF y Excel; el gerente solo obtiene su sucursal | Automática con BD ✔ + sistema completo | ✅ Aceptada | PDF y Excel válidos para administradora y gerente; el gerente recibe solo su sucursal · `evidencia/entrega/integracion-3-dic/carga-y-sistema.txt`. Los archivos se abrieron en P-05 |
| — | Foto de prenda | Solo JPG, PNG o WebP de hasta 5 MB, reconocidos por su contenido; no se puede salir de la carpeta de fotos | Automática (dominio y middleware) | ✅ Aceptada | `pruebas-api.txt` (`fotos.dominio`, `subirFoto.middleware`) |
| — | Historial por sucursal | Un gerente solo consulta el historial de existencias de su sucursal | Automática con BD | ✅ Aceptada | PR #70: el gerente recibe 403 en el historial de otra sucursal · `api/test/inventario.historial.test.js` |

## 5. Requerimientos no funcionales y reglas de negocio

| ID | Requerimiento | Criterio de aceptación | Tipo de prueba | Resultado | Evidencia |
|---|---|---|---|---|---|
| RNF-08 | Respaldo diario | `pg_dump` comprimido todos los días a las 10:00 p. m. en `./backups` | Configuración + restauración | ✅ Aceptada | P-06: el respaldo automático del 2 de diciembre (10:00 p. m.) se restauró en una base temporal con las mismas filas · `evidencia/entrega/integracion-3-dic/carga-y-sistema.txt` |
| — | Existencia nunca negativa | Dos ventas simultáneas de la última pieza: una se rechaza | Diseño (`FOR UPDATE` + `CHECK`) + sistema completo | ✅ Aceptada | P-02: en 3 rondas una venta da 201 y la otra 409; la existencia queda en 0 · `evidencia/entrega/sistema-completo-4-dic/resultados.txt` |
| — | Despliegue con Docker | `docker compose up -d --build` levanta PostgreSQL, Keycloak, API y web; `/health` responde `ok` | Manual | 🟡 Parcial | `/health` responde 200 tras reconstruir API y web (P-00); falta levantar desde cero, sin volúmenes previos |
| RNF-03 | Carga concurrente | 30 usuarios consultan al mismo tiempo sin errores | Automática (`carga.js`, 2 corridas de 600 consultas) | ✅ Aceptada | 0 errores; p95 de 952 ms y 589 ms · `evidencia/entrega/integracion-3-dic/README.md` |
| — | Secretos fuera del repositorio | Solo se versiona `.env.example`; `.env` está en `.gitignore` | Revisión | ✅ Aceptada | `.gitignore` |
| — | Proceso GitFlow | Todo cambio entra a `develop` por Pull Request revisado por otra persona; las versiones se publican en `main` con etiqueta | Revisión del historial | ✅ Aceptada | PR #1 a #73; etiqueta y release `v0.1.0` en `main`; `v0.2.0` y `v0.3.0` marcan el cierre de los sprints 2 y 3 en `develop` (6 dic) |

## 6. Prueba en navegadores

La web se usa desde la computadora de la tienda, así que se revisa en los tres navegadores más comunes. Se hace en **modo demo** (`cd web && npm run dev`, http://localhost:5173) y, si hay Docker, se repite con la API real. Quien la haga marca ✅ o describe el problema.

| # | Qué revisar | Chrome | Edge | Firefox |
|---|---|---|---|---|
| N-01 | Entrar como administradora y como gerente; el menú cambia según el rol | ✅ | ✅ | ✅ |
| N-02 | Inicio: las cuatro cifras abren su pantalla con el filtro puesto | ✅ | ✅ | ✅ |
| N-03 | Catálogo en tabla y en cuadrícula; búsqueda y filtros | ✅ | ✅ | ✅ |
| N-04 | Alta de prenda con foto (JPG o PNG) y vista previa | ✅ | ✅ | ✅ |
| N-05 | Existencias: filtros *Stock bajo* y *Agotadas*; al volver de una ficha se conservan | ✅ | ✅ | ✅ |
| N-06 | Cargar inventario: pegar filas desde Excel y subir el CSV de la plantilla | ✅ | ✅ | ✅ |
| N-07 | Traspasos: aprobar, marcar en camino y recibir; el contador del menú baja | ✅ | ✅ | ✅ |
| N-08 | Campana de avisos: abrir, marcar como leído, ir al traspaso | ✅ | ✅ | ✅ |
| N-09 | Reportes: ver los tres y descargar PDF y Excel (con la API real) | ✅ | ✅ | ✅ |
| N-10 | Usuarios: alta con validación, editar, desactivar | ✅ | ✅ | ✅ |
| N-11 | Ventana angosta (≈1280 px y ≈1024 px): nada se corta ni se encima | ✅ | ✅ | ✅ |

Navegadores y versiones usados: Chrome 158.0.8127.108 · Edge 158.0.4370.61 · Firefox 137.0.1 · Fecha y quién: 10 dic 2026 · RocioCastillo25 (Chrome y Edge a mano; los tres navegadores con los scripts de `evidencia/entrega/navegadores-10-dic/`, N-09 con la API real)

## 7. Pruebas con el sistema completo

Se ejecutan con Docker, idealmente antes o durante la demostración con la dueña. Quien las corra marca el resultado y la fecha.

| ID | Pasos | Resultado esperado | Resultado | Fecha / quién |
|---|---|---|---|---|
| P-00 | `cp .env.example .env`, `docker compose up -d --build`, `curl http://localhost:3000/health` y abrir http://localhost:5173 | `{"status":"ok","db":"ok"}` y la web pide iniciar sesión en Keycloak | 🟡 Parcial: `/health` 200 y la web responde 200 tras reconstruir; falta levantar desde cero sin volúmenes | 3 dic · kar5788-S (PR #69) |
| P-01 | Llamar `GET /api/v1/usuarios` sin token y luego con el token de un empleado | ✅ Sin token, 401; empleado en `GET /usuarios`, 403 | 3 dic · kar5788-S (PR #69) |
| P-02 | Con dos sesiones de empleado de la misma sucursal, vender al mismo tiempo la última pieza | Una venta da 201 y la otra 409; la existencia queda en 0 | ✅ En 3 rondas, una 201 y otra 409; existencia final 0 (dos sesiones del mismo empleado) | 4 dic · RocioCastillo25 |
| P-03 | `cd api && npm test` con la base levantada | ✅ 120 pasan, 0 omitidas | 3 dic · kar5788-S (PR #69) |
| P-04 | Solicitar un traspaso, aprobarlo como gerente del origen, enviarlo y recibirlo en el destino | El inventario se mueve; quien solicitó ve el aviso en la campana; otro usuario no lo ve | ✅ Stock 3→2 en el origen y 6→7 en el destino; avisos al solicitante y al origen; el empleado no los ve (403 al traspaso) | 4 dic · RocioCastillo25 |
| P-05 | Como administradora descargar existencias, más vendidos y stock bajo en PDF y Excel; repetir como gerente | Los archivos abren; el gerente no puede pedir *más vendidos* (403) | 🟡 Parcial: existencias en PDF y Excel como administradora y gerente; gerente en *más vendidos*, 403. Faltan stock bajo y más vendidos en archivo, y abrir los archivos. **4 dic: ✅** los tres reportes en PDF y Excel; los Excel se abrieron y los PDF están completos | 3 dic · kar5788-S (PR #69) · 4 dic · RocioCastillo25 |
| P-06 | `docker compose exec backup sh /scripts/backup.sh` (o esperar a las 10:00 p. m.) | Aparece un `.sql.gz` en `./backups` que se puede restaurar | ✅ Se restauró el respaldo del 2 dic; coinciden prendas, inventario, traspasos y usuarios | 3 dic · kar5788-S (PR #69) |
| P-07 | Web con la API real: dar de alta una prenda con foto y cargar un CSV | La prenda, la foto y las existencias aparecen en la app móvil | 🟡 Parcial: prenda con foto y CSV en la web; la API entrega prenda, foto y existencias por escaneo como empleado. Falta verla en un teléfono | 4 dic · RocioCastillo25 |
| P-08 | Web: crear un usuario gerente y entrar con él | Puede iniciar sesión en Keycloak y solo ve su sucursal | ✅ `gerente.zacatlan` entra y solo ve Zacatlán; 403 al pedir otra sucursal | 4 dic · RocioCastillo25 |

## Hallazgos abiertos

| Hallazgo | Responsable | Dónde |
|---|---|---|
| Traspasos y avisos de la app con la API real (MOV-05) | MonicaItzel25 | PR #66 |
| Pruebas con el sistema completo (sección 7): falta P-00 desde cero (sin volúmenes) y ver en un teléfono lo de P-07. HTTPS no aplica: la entrega es local | Equipo | PR #69, `sistema-completo-4-dic/` |

Resueltos el 4 y 6 de diciembre: la alerta de stock bajo ya no cuenta las agotadas y el historial se limita a la sucursal del gerente (#70); traspasos y avisos de la app fusionados (#66) y push de la API listo (#67), aplazado en la entrega.

## Aceptación de la dueña (Product Owner)

| Entrega | Fecha | Comentarios | Firma |
|---|---|---|---|
| `v0.1.0` · catálogo, carga inicial, búsqueda y ficha | | | |
| `v1.0.0` · traspasos, avisos, reportes, usuarios, historial, venta y escáner | | | |
