# Señal de existencia baja en la ficha (Historia 4)

## Regla

Una existencia es **baja** cuando su cantidad es mayor que cero y **no pasa** del umbral de alerta de la prenda (`cantidad <= umbral_alerta`). Con cantidad cero es **agotada**. Se comunica con ícono y texto ("Stock bajo", "Agotado"), no solo con color. La app solo informa: no bloquea ventas ni traspasos; la API conserva las reglas de inventario.

## Verificación con la respuesta real de la API (T024)

Respuesta de `GET /prendas/1` observada en la corrida con Docker del 3 de diciembre (hora local), con la API de `develop`:

| Campo | Valor observado |
|---|---|
| `umbral_alerta` | `2` (llega en la respuesta; no se usa el valor de respaldo) |
| Huauchinango, talla M | 6 piezas: disponible |
| Huauchinango, talla G | 2 piezas: **stock bajo** (igual al umbral) |
| Zacatlán, talla M | 3 piezas: disponible |
| Chignahuapan, talla M | 0 piezas: **agotado** |

Resultado: `umbral_alerta` se mapea correctamente desde la API y coincide con el valor de respaldo de la app (2). **No hubo discrepancia**, por eso no se cambió el mapeo (T025).

## Pruebas automáticas

- `test/data/stock_item_test.dart`: cero, igual al umbral, por debajo y por encima; umbral propio de cada prenda; valor de respaldo cuando falta `umbral_alerta`.
- `test/shared/stock_badge_test.dart`: texto, ícono y semántica de la señal.
- `test/features/ficha_prenda/matriz_existencias_test.dart`: la matriz de la ficha con los datos reales de la tabla anterior.

## Cambio

La etiqueta de la señal pasó de "Pocas piezas" a **"Stock bajo"**, para coincidir con el plan y con el nombre que usa la web.
