# CheckLizz · Web

Página para la **administradora** y los **gerentes** de Moda de Lizz. Desde aquí se administra el catálogo y el inventario de las 5 sucursales, se controlan los traspasos, se consultan reportes y se gestionan las cuentas. Los empleados usan la app móvil: si entran a la web, se les indica que usen la app.

## Pantallas

| Pantalla | Ruta | Quién | Qué hace |
|---|---|---|---|
| Inicio | `/` | Administradora y gerentes | Lo que hay que atender hoy: traspasos que esperan tu acción, traspasos en curso, prendas agotadas o con stock bajo y accesos rápidos. |
| Catálogo | `/catalogo` | Administradora y gerentes | Prendas con su existencia total, en tabla o cuadrícula. Búsqueda y filtros por categoría, talla, color y sucursal. |
| Ficha de prenda | `/prendas/:id` | Administradora y gerentes | Datos, foto y existencias por sucursal, talla y color. |
| Alta y edición de prenda | `/prendas/nueva`, `/prendas/:id/editar` | Administradora y gerentes | Formulario con foto (JPG, PNG o WebP, hasta 5 MB) y desactivación de la prenda. |
| Existencias | `/existencias` | Administradora (todas) y gerentes (su sucursal) | Existencias por prenda, talla y color. Resumen de piezas, stock bajo y agotadas, que también funcionan como filtros. |
| Historial de movimientos | `/existencias/:id/historial` | Administradora y gerentes | Auditoría de una existencia: altas, ventas, traspasos y ajustes, con quién y cuándo. |
| Cargar inventario | `/carga` | Administradora y gerentes (su sucursal) | Captura por filas, pegado desde Excel o archivo CSV, para sumar piezas o reemplazar un conteo. |
| Traspasos | `/traspasos`, `/traspasos/:id` | Administradora y gerentes | Aprobar, rechazar, marcar en camino y marcar recibido, según el rol y la sucursal. Al recibir, se mueve el inventario. |
| Reportes | `/reportes` | Administradora y gerentes | Existencias, más vendidos (solo administradora) y stock bajo, con descarga en PDF o Excel. |
| Usuarios | `/usuarios` | Solo administradora | Alta, edición, activación y desactivación de cuentas (también en Keycloak). |
| Avisos | Campana en la barra superior | Administradora y gerentes | Avisos de traspasos: contador de no leídos, lista y marcar como leídos. |

Los **filtros** del catálogo y de existencias se guardan en la dirección (por ejemplo `/existencias?estado=agotado`): se conservan al volver de una ficha y el enlace se puede compartir. **"Volver"** regresa a la pantalla de donde llegaste.

## Cómo correrla

```bash
cd web
npm install
cp .env.example .env   # opcional
npm run dev            # http://localhost:5173
```

- `VITE_USE_MOCK=true` (por defecto): **modo demo** con datos simulados, sin Docker. Entras eligiendo un rol: administradora o gerente de Huauchinango. Los cambios viven en memoria y se pierden al recargar.
- `VITE_USE_MOCK=false`: inicia sesión con Keycloak y usa la API. Levanta todo desde la raíz con `docker compose up -d`; la web queda en http://localhost:5173 (servicio `web`).

## Pruebas

```bash
npm test         # pruebas de aceptación y de reglas (node --test, sin navegador)
npm run build    # comprueba que la web compila
```

Las pruebas usan el repositorio simulado, que replica las reglas de la API: permisos por rol y sucursal, transiciones de traspasos, código de barras y usuario únicos, y cantidades no negativas. Así se prueban las reglas sin levantar Docker. Lo que solo se ve con la API real, como Keycloak o la descarga de reportes, se prueba aparte con `docker compose`.

## Estructura

```
src/
├── config.js             # variables de entorno
├── api/                  # httpClient (fetch + token Bearer + errores) y fotos
├── auth/
│   ├── AuthProvider.jsx  # sesión (Keycloak o demo) e inyección del repositorio
│   └── menu.js           # enlaces del menú y qué roles ven cada uno
├── repositories/         # apiRepository (real) y mockRepository (simulado), misma interfaz
├── components/           # Layout, campana de avisos, Volver, estados (cargando/vacío/error), indicadores
└── pages/
    ├── *Page.jsx         # una pantalla por archivo
    └── *.js              # reglas y cálculos de cada pantalla, sin interfaz (son los que se prueban)
test/                     # una prueba por módulo de pages/*.js
```

- Las páginas **nunca llaman a `fetch`**: piden los datos al repositorio que reciben por contexto (`useAuth().repo`).
- Las **reglas** (quién puede aprobar un traspaso, qué filas cuentan como stock bajo, cómo se valida un usuario) viven en `pages/*.js` sin React, para poder probarlas con `node --test`. La API siempre vuelve a validar: ocultar un botón no protege una operación.

### Agregar una pantalla

1. Crea `pages/NombrePage.jsx` y, si tiene reglas, `pages/nombre.js` con su prueba en `test/`.
2. Agrega la ruta en `App.jsx` y el enlace en `auth/menu.js`, con los roles que pueden verla.
3. Si usa un endpoint nuevo, agrégalo en **los dos** repositorios: `apiRepository.js` y `mockRepository.js`, este último con las mismas reglas que la API.

## Pendientes conocidos

- `GET /inventario/{id}/historial` no revisa la sucursal del gerente. La web solo muestra el enlace en su sucursal, pero la regla debe quedar en la API.
- La API no envía avisos en tiempo real: la campana consulta el contador cada minuto, al cambiar de pantalla y al volver a la pestaña.
