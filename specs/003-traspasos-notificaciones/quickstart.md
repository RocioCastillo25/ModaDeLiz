# Guía de validación: Traspasos y notificaciones

Pasos para comprobar que la funcionalidad cumple la especificación. Contratos: [traspasos-notificaciones-api.md](contracts/traspasos-notificaciones-api.md), [push-dispositivos-propuesta.md](contracts/push-dispositivos-propuesta.md) e [internal-interfaces.md](contracts/internal-interfaces.md). Modelo: [data-model.md](data-model.md).

## Requisitos previos

- Flutter instalado y teléfono Android con depuración USB (como en el Sprint 2).
- Desde `mobile/`: `flutter pub get`.
- Para la prueba real: Keycloak, API y base de datos del Integrante 2 encendidos y el teléfono en la misma red.
- Para el push: proyecto de mensajería, `google-services.json` local y soporte del servidor (ver propuesta). **Sin esto, solo se validan las secciones 1 a 4.**

## 1. Pruebas automáticas y análisis

```text
flutter analyze
flutter test
```

Resultado esperado: sin avisos y todo en verde, incluidas las pruebas de solicitud, listas, detalle, avisos, doble envío, 409, 403 y no duplicación.

## 2. Con datos de ejemplo (sin servicios)

```text
flutter run --dart-define=USE_MOCK=true
```

| # | Prueba | Resultado esperado |
|---|--------|--------------------|
| 1 | Entrar como `demo.vendedor`; en una ficha tocar "Solicitar traspaso" | Se abre el formulario con la prenda |
| 2 | Elegir un origen | Solo aparecen sucursales con piezas, nunca la propia |
| 3 | Agregar una línea (talla y color del origen) con cantidad | Aparece en la lista |
| 4 | Intentar agregar la misma talla y color | No se repite; se indica que ya está |
| 5 | Agregar varias líneas y quitar una | La lista se actualiza |
| 6 | Cantidad vacía, cero, negativa o decimal | No se puede continuar; se indica la línea |
| 7 | Cantidad mayor a la del origen | Aviso con la existencia visible, pero se puede enviar |
| 8 | Cambiar de origen con líneas armadas | Aviso de que la lista se vacía |
| 9 | Continuar y confirmar | Resumen con todas las líneas, origen y destino |
| 10 | Confirmar con doble toque | Una sola solicitud |
| 11 | Abrir "Mis solicitudes" | La nueva aparece como "Solicitado" |
| 12 | Filtrar por estado | Solo las de ese estado; se puede quitar |
| 13 | Abrir una solicitud | Detalle con estado (texto e ícono), sucursales, quién y fechas |
| 14 | Ver el indicador de la pantalla principal | Número de avisos sin leer |
| 15 | Abrir "Notificaciones", tocar un aviso | Abre el detalle y baja el indicador |
| 16 | "Marcar todo como leído" | Indicador en cero |
| 17 | Entrar como `demo.encargado` | Aparece "Traspasos de mi sucursal" en solo lectura, sin botones de acción |

## 3. Contra el sistema real

```text
flutter run --dart-define=USE_MOCK=false ^
  --dart-define=API_BASE_URL=http://<IP-de-la-PC>:3000/api/v1 ^
  --dart-define=KEYCLOAK_BASE_URL=http://<IP-de-la-PC>:8080
```

Repetir la sección 2 y comprobar además:
- Una solicitud rechazada por existencia insuficiente muestra la existencia vigente y no crea nada.
- Que `usuario_solicita` coincida con el usuario de `GET /me` ("Mis solicitudes" del gerente).
- Con la web: aprobar y marcar en camino la solicitud desde la mesa de control; en la app, el indicador sube en menos de 1 minuto y el detalle muestra el estado nuevo.
- Sin conexión: se avisa y no se intenta enviar.

## 4. Sesión y permisos

- Con el token vencido, las pantallas nuevas renuevan la sesión sin pedir contraseña (Sprint 2).
- Un 403 muestra el aviso de falta de permisos sin cerrar la sesión.
- Al cerrar sesión, el indicador y los datos de traspasos desaparecen.

## 5. Notificaciones push (cuando existan las piezas)

| # | Prueba | Resultado esperado |
|---|--------|--------------------|
| 1 | Primer inicio de sesión | Explicación del uso de los avisos y luego el permiso del sistema |
| 2 | Negar el permiso | La app sigue con los avisos dentro de ella |
| 3 | Con la app cerrada, cambiar el estado desde la web | El teléfono muestra una notificación en menos de 1 minuto |
| 4 | Tocar la notificación | Abre el detalle correcto y el aviso queda leído |
| 5 | El mismo cambio con la app abierta | Un solo aviso, sin duplicado |
| 6 | Cerrar sesión | El teléfono deja de recibir avisos de esa cuenta |
| 7 | Sin el soporte del servidor | Ningún error visible |

## 6. Cierre del sprint

- APK de prueba para la dueña, probado en un teléfono físico.
- Evidencia para la bitácora: capturas de solicitud, lista, detalle y avisos, sin datos personales en la barra de estado ni en el panel de notificaciones.
- Etiqueta `v0.3.0` coordinada con el Integrante 4.
