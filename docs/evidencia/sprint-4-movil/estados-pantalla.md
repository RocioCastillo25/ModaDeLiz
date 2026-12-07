# Estados de las pantallas que consultan datos (T039)

Cada pantalla que consulta información maneja cuatro estados visibles: cargando, con datos, vacío y error con reintento (`docs/reglas.md`, X). La tabla indica la prueba automática que lo respalda. Todas son pruebas de ViewModel con repositorios simulados, salvo que se indique otra cosa.

| Pantalla | Cargando | Con datos | Vacío | Error con reintento |
|---|---|---|---|---|
| Búsqueda | `muestra "cargando" mientras espera la respuesta` | `al abrir muestra las prendas…`; con 500 resultados se pinta por bloques de 20 | `sin coincidencias muestra el estado vacío` | `un fallo de red muestra un mensaje claro y permite reintentar`; `un error del servicio no muestra detalles técnicos` |
| Ficha de prenda | pruebas de `ficha_view_model_test.dart` | `matriz_existencias_test.dart` (disponible, stock bajo, agotado) | *(widget)* `sin existencias registradas lo dice con claridad` | `un fallo de red muestra un mensaje claro y reintentar vuelve a cargar`; `si falla al actualizar, conserva los datos…` |
| Mis solicitudes y traspasos de la sucursal | `mis_solicitudes_view_model_test.dart` | idem | `sin solicitudes muestra el estado vacío` | `un fallo de red…`; `si falla al actualizar, conserva la lista…` |
| Detalle de traspaso | `traspaso_detalle_view_model_test.dart` | idem | no aplica: siempre hay un traspaso | `un fallo de red permite reintentar` |
| Avisos | `notificaciones_view_model_test.dart` | idem | `sin avisos muestra el estado vacío` | `un fallo muestra un mensaje claro y permite reintentar` |

## Excepciones de flujo

- **Ficha de prenda:** no tiene un estado "vacío" propio; una prenda sin existencias se muestra con el texto "Esta prenda aún no tiene existencias registradas." dentro de los datos.
- **Detalle de traspaso:** no tiene estado vacío, porque siempre se abre desde un traspaso existente.
- **Cargando y error en vistas:** la parte visual (indicador y botón "Reintentar") se comprueba en el teléfono durante T017 y T034; aquí solo se prueba el estado del ViewModel.
