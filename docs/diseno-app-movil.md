# Rediseño y sistema de diseño de la app móvil CheckLizz

**Estado:** propuesta de diseño. Los cuatro cambios de color de prioridad P1 ya están aplicados y verificados en un teléfono Android (ver la sección 8). El resto se aplicaría después de la entrega (11 de diciembre), mediante un feature de Spec Kit propio.

**Decisiones de partida (confirmadas con el equipo):**

- La paleta base es la vigente: **rosa pastel y blanco con vidrio discreto** (`docs/project-context.md`, sección 12, y `docs/reglas.md`, XIV). El tema oscuro del pitch original quedó sustituido y no se usa como base.
- El alcance inicial fue **solo documento**. Después se aprobó aplicar únicamente los cuatro cambios de color P1, por ser de bajo riesgo.
- Se mantiene la lógica, las llamadas a la API y el manejo de sesión (`docs/reglas.md`, XIV.5).

**Sobre las skills pedidas.** "Brand Guidelines", "Canvas Design", "Theme Factory" y "Senior Designer Taste" no existen en este entorno y no se pueden instalar desde aquí. No cargué ninguna skill para este documento: apliqué directamente los criterios de WCAG 2.2, Material Design 3 y las Human Interface Guidelines, y medí los contrastes con cálculo propio. Si se quiere revisar con una skill concreta (por ejemplo `frontend-design` o `design-system`), se puede hacer en una segunda pasada.

---

## 1. Diagnóstico del diseño actual

Fuente: `mobile/lib/core/theme/`, `shared/` y las vistas de `auth` y `home`, más los contrastes calculados con la fórmula de WCAG.

### Lo que funciona y se conserva

- Identidad clara: logo, rosa del logo, degradado de fondo y tarjetas de vidrio (blanco al 60 %, borde claro, desenfoque 14, sombra rosada).
- Texto principal ciruela `#3A1030` con contraste 12,6:1 sobre el rosa y 16,2:1 sobre blanco.
- Botones de 56 px de alto como mínimo, esquinas de 16 y foco violeta de 2 a 3 px.
- Animación breve (200 ms) que respeta la preferencia de reducir movimiento (`Motion.of`).
- Mensajes de error genéricos y con región en vivo para lectores de pantalla.

### Problemas detectados

| # | Hallazgo | Medida | Efecto |
|---|---|---|---|
| D1 | Texto blanco sobre el inicio del degradado del botón principal (`#EC5FA8`) | 3,10:1 (mínimo AA para texto normal: 4,5:1) | El lado izquierdo de "Iniciar sesión" se lee peor con sol o brillo bajo |
| D2 | Rosa fuerte `#D6338A` como color de texto (Reintentar, texto de botones secundarios, etiqueta "Tu sucursal") | 4,47:1 sobre blanco y 3,48:1 sobre el rosa de fondo | Queda justo debajo del mínimo; sobre el fondo rosa claramente por debajo |
| D3 | Ámbar `#A86400` para avisos | 3,65:1 sobre el rosa de fondo | Avisos como "Tu sesión venció" y "MODO DE PRUEBA" se leen con esfuerzo |
| D4 | Borde de los campos `#E9B3D0` | 1,78:1 sobre blanco (mínimo para componentes de interfaz: 3:1) | El campo de texto casi no se distingue del fondo con luz fuerte |
| D5 | Violeta de foco `#7C5CE0` sobre el fondo rosa | 3,67:1 | El anillo de foco es visible pero débil con teclado o lector externo |
| D6 | Cian de información `#0E8FA3` sobre blanco | 3,83:1 | Si se usa como texto, no llega a 4,5:1 |
| D7 | Tamaños de letra sueltos en las vistas: 13, 15, 16, 17, 18, 22, 24, 28 y 48 | Sin escala nombrada | Cuesta mantener jerarquía consistente entre pantallas |
| D8 | Espaciados repetidos como números (8, 12, 14, 16, 20, 24) | Sin escala nombrada | Variaciones sutiles entre pantallas |
| D9 | Con la letra del sistema al 150 % y 200 % hubo desbordes (aviso de modo de prueba y fila "Sucursal") | Corregidos el 6 de diciembre | Un desborde silencioso en una pantalla pequeña oculta información |
| D10 | En la pantalla principal el botón "Cerrar sesión" está fijo al pie y la lista de secciones se desplaza encima | Con la letra al 200 % la zona de la lista se reduce y una sección puede quedar parcialmente visible junto al botón | Pierde espacio útil con texto grande |
| D11 | El aviso para el administrador explica que su cuenta trabaja en la web, pero no dice cuál es la dirección; solo ofrece "Volver al inicio de sesión" | Observado en `admin_notice_view.dart` | La persona sabe que debe usar la web, pero no a dónde ir |
| D12 | La pantalla de arranque (al restaurar la sesión) muestra el logo y un indicador, sin texto | Observado en el teléfono | Un lector de pantalla no anuncia nada mientras carga |
| D13 | El inicio de sesión no muestra el logo de Moda D' Liz, solo el texto "CheckLizz"; `docs/project-context.md` (sección 12) pide el logo en el inicio de sesión | Observado en el teléfono | Se aleja de la identidad de marca definida |

---

## 2. Lista de mejoras prioritarias

| Prioridad | Mejora | Resuelve | Esfuerzo |
|---|---|---|---|
| P1 | Oscurecer el degradado del botón principal para que el texto blanco cumpla 4,5:1 en todo el botón | D1 | Bajo (un valor) |
| P1 | Crear el token `pinkText` (`#B8226F`) para texto y enlaces en rosa, y usarlo en lugar de `pink` cuando sea texto | D2 | Bajo |
| P1 | Oscurecer el ámbar a `#8A5000` | D3 | Bajo (un valor) |
| P1 | Borde de campos a `#B86A97` | D4 | Bajo (un valor) |
| P2 | Foco violeta a `#6B4BD1` y cian a `#0B7285` | D5, D6 | Bajo |
| P2 | Escala tipográfica y de espaciado con nombres, usada por todas las pantallas | D7, D8 | Medio |
| P2 | En la pantalla principal, mover "Cerrar sesión" al final de la lista (con espacio inferior) cuando la letra sea grande | D10 | Bajo |
| P3 | Aviso de administrador con la dirección de la web y un botón secundario "Copiar dirección" | D11 | Medio (requiere conocer la dirección de la web) |
| P3 | Pantalla de arranque con texto "Abriendo CheckLizz…" y etiqueta para lectores de pantalla | D12 | Bajo |
| P2 | Mostrar el logo de Moda D' Liz en el inicio de sesión, como pide la sección 12 | D13 | Bajo |
| P3 | Variante "vibrante" solo para superficies decorativas (sin texto) | Identidad | Bajo |

---

## 3. Sistema de diseño

### 3.1 Principios

1. **Una mano y rapidez:** acciones principales en la mitad inferior, objetivos táctiles de 48 px o más, pocos pasos.
2. **Vidrio discreto:** el vidrio es para agrupar, no para decorar. Máximo dos capas de vidrio visibles por pantalla.
3. **Nunca solo color:** los estados llevan ícono y texto además del color (stock bajo, errores, avisos).
4. **Un solo origen de valores:** todo sale de `core/theme`. Las pantallas no escriben colores, tamaños ni espacios sueltos.
5. **Movimiento con propósito:** breve (150 a 250 ms), sin retrasar la operación, y cero movimiento si el sistema lo pide.

### 3.2 Colores

Los valores "actual" salen de `AppColors`. Los marcados como **nuevo** son la propuesta; todos se calcularon contra WCAG 2.2 AA.

| Token | Actual | Propuesto | Uso | Contraste propuesto |
|---|---|---|---|---|
| `backgroundStart` | `#FFD9EA` | igual | Inicio del degradado de fondo | — |
| `backgroundEnd` | `#FFFFFF` | igual | Fin del degradado y fondo base | — |
| `pink` | `#D6338A` | igual | Relleno de insignias, íconos grandes, decoración (nunca texto pequeño) | íconos: 3,48:1 sobre rosa (cumple 3:1) |
| `pinkText` | no existe | **`#B8226F`** | Texto y enlaces en rosa | 4,68:1 sobre rosa, 6,01:1 sobre blanco |
| `pinkSoft` | `#F9A8D4` | igual | Resaltados, fondos suaves (sin texto) | — |
| `primaryGradient` | `#EC5FA8` a `#C72A7F` | **`#D12F86` a `#B8226F`** | Botón principal con texto blanco | 4,71:1 a 6,01:1 |
| `violet` (foco) | `#7C5CE0` | **`#6B4BD1`** | Anillo de foco y detalles | 4,61:1 sobre rosa |
| `info` (antes `cyan`) | `#0E8FA3` | **`#0B7285`** | Información | 5,59:1 sobre blanco |
| `warning` (antes `amber`) | `#A86400` | **`#8A5000`** | Avisos | 5,07:1 sobre rosa, 6,51:1 sobre blanco |
| `danger` | `#C0264F` | igual | Errores | 5,78:1 sobre blanco |
| `textPrimary` | `#3A1030` | igual | Texto principal | 12,62:1 sobre rosa |
| `textSecondary` | `#6E4C62` | igual | Texto de apoyo | 5,70:1 sobre rosa |
| `onPrimary` | `#FFFFFF` | igual | Texto sobre el botón principal | ver `primaryGradient` |
| `fieldBorder` | `#E9B3D0` | **`#B86A97`** | Borde de campos | 3,79:1 sobre blanco |
| `fieldFill` | blanco 70 % | igual | Relleno de campos | — |
| `glass` | blanco 60 % | igual | Tarjeta de vidrio | — |
| `glassBorder` | blanco 90 % | igual | Borde de vidrio | — |
| `glassShadow` | rosa 15 % | igual | Sombra de vidrio | — |
| `disabled` | `#EAD7E2` | igual | Botón deshabilitado (texto `textSecondary`, 5,33:1) | — |
| `scrim` | negro 40 % | igual | Velo sobre la cámara | — |

> **Nota de verificación:** el borde `#B86A97` queda en 2,95:1 contra el fondo rosa. Se mide contra el relleno del campo (casi blanco), que es lo adyacente; hay que confirmarlo en el teléfono. Si no basta, se sube a `#A8588A`.

### 3.3 Tokens de espaciado, radios, sombras, opacidad y elevación

| Familia | Token | Valor | Uso |
|---|---|---|---|
| Espaciado (base 4) | `space-1` a `space-8` | 4, 8, 12, 16, 20, 24, 32, 40 | Márgenes y separaciones |
| | `screen-padding` | 24 | Margen lateral de pantalla |
| | `gap-field` | 16 | Entre campos |
| | `gap-section` | 24 | Entre bloques |
| Radios | `radius-sm` | 12 | Insignias y chips |
| | `radius-md` | 16 | Campos y botones |
| | `radius-lg` | 24 | Tarjetas de vidrio |
| | `radius-full` | 999 | Píldoras y círculos |
| Sombras | `shadow-glass` | rosa 15 %, desenfoque 24, desplazamiento 0/10 | Tarjetas de vidrio |
| | `shadow-press` | rosa 20 %, desenfoque 8, desplazamiento 0/2 | Botón pulsado |
| Opacidad | `opacity-glass` | 0,60 | Relleno de vidrio |
| | `opacity-disabled` | 0,60 | Elementos no disponibles |
| | `opacity-scrim` | 0,40 | Velo sobre cámara |
| Elevación | `elevation-0` | sin sombra | Fondo y listas |
| | `elevation-1` | `shadow-glass` | Tarjetas |
| | `elevation-2` | `shadow-glass` + borde `pink` 1,5 | Tarjeta seleccionada o con foco |
| Movimiento | `motion-short` | 200 ms | Cambios de estado |
| | `motion-enter` | 250 ms, curva de salida suave | Aparición de pantalla |
| | `motion-reduced` | 0 ms | Si el sistema pide reducir animaciones |

### 3.4 Tipografía

Fuente: la sans-serif del sistema (Roboto en Android, San Francisco en iPhone). No se descargan fuentes: ahorra tamaño y funciona sin red.

| Estilo | Tamaño | Peso | Altura de línea | Uso |
|---|---|---|---|---|
| `display` | 40 | 800 | 1,1 | Nombre de la app en el inicio de sesión (hoy 48) |
| `title-lg` | 24 | 700 | 1,25 | Nombre de la persona, títulos de pantalla |
| `title-md` | 20 | 700 | 1,3 | Títulos de tarjeta |
| `body-lg` | 17 | 600 | 1,35 | Texto de tarjetas de sección |
| `body` | 16 | 400 | 1,4 | Texto general |
| `label` | 16 | 700 | 1,2 | Botones |
| `caption` | 14 | 400 | 1,35 | Texto de apoyo (mínimo, no se usa 13) |

Reglas: nunca menos de 14. Los tamaños escalan con la letra del sistema hasta 200 %. Si un texto no cabe, se parte por palabras en lugar de recortarse.

### 3.5 Componentes

**Botón principal (`PrimaryButton`)**
- Alto mínimo 56, ancho completo, radio `radius-md`, degradado `primaryGradient`, texto `label` blanco.
- Estados: normal; pulsado (`shadow-press`, 97 % de escala en 100 ms); foco (borde `violet` 3); cargando (indicador de 24 px, el botón no se puede volver a tocar, etiqueta de accesibilidad "…, cargando"); deshabilitado (`disabled`, texto `textSecondary`).

**Botón secundario**
- Alto mínimo 56, borde `pinkText` 1,5, fondo `glass`, texto `pinkText`.

**Botón de texto**
- Área táctil de 48 por 48, texto `pinkText`.

**Campo de texto**
- Relleno `fieldFill`, borde `fieldBorder` 1, radio 16, etiqueta flotante, ícono a la izquierda en `pinkText`.
- Foco: borde `violet` 2. Error: borde `danger` 2 y texto de error debajo con ícono.

**Tarjeta de vidrio (`GlassCard`)**
- Vidrio al 60 %, desenfoque 14, borde claro 1,5, radio 24, `shadow-glass`, relleno 20.
- Una tarjeta nunca va dentro de otra.

**Aviso (`ErrorMessage` y variantes)**
- Ícono y texto, fondo del color del estado al 12 %, borde al 60 %, radio 14, región en vivo.
- Variantes: error (`danger`), advertencia (`warning`), información (`info`).
- Con acción: botón "Reintentar" alineado a la derecha, área táctil de 48.

**Insignia de existencia**
- "Agotado" (ícono de círculo tachado) y "Stock bajo" (ícono de advertencia): siempre ícono y texto, color de apoyo.

**Encabezado de pantalla**
- Botón "Volver" de 48, título `title-lg` en una línea, hasta dos si la letra es grande.

**Navegación**
- La app es de pantalla principal con secciones: no hay barra inferior en esta etapa. Las secciones son tarjetas de 64 px de alto como mínimo, con ícono, título y flecha.

**Estados transversales**
- Cargando: indicador con texto breve ("Cargando…"); en listas, marcador de posición con el tamaño final para evitar saltos.
- Vacío: ícono, una frase y, si aplica, una acción.
- Error: mensaje claro, sin códigos, y botón "Reintentar".
- Sin conexión: aviso fijo y acciones que modifican datos deshabilitadas.

### 3.6 Variantes

| Variante | Qué cambia | Cuándo |
|---|---|---|
| **Base (actual con ajustes)** | Lo descrito arriba | Toda la app |
| **Minimalista** | Sin desenfoque en tarjetas (blanco 85 %), sombra más suave, degradado de fondo más tenue (`#FFEAF3` a blanco) | Teléfonos de gama baja o si el desenfoque afecta la fluidez |
| **Vibrante** | Fondo con degradado más intenso (`#FFC2DE` a blanco), detalles decorativos en `pinkSoft`, botón con degradado original `#EC5FA8` a `#C72A7F` solo si el texto es grande y en negrita (≥ 18,7 px) | Pantalla de bienvenida e inicio de sesión, si se quiere más presencia de marca |

La variante vibrante nunca se usa para texto pequeño sobre el degradado claro.

### 3.7 Reglas de uso

- Un solo botón principal por pantalla o por hoja.
- Nunca poner texto en `pink` o `pinkSoft`; para texto se usa `pinkText`.
- Un estado nunca depende solo del color.
- Los mensajes de error no mencionan códigos, rutas ni nombres internos, y no dicen si el usuario existe.
- Todo objetivo táctil mide al menos 48 por 48.
- Los textos en español con tildes y signos de apertura.
- No se muestran precios, descuentos ni totales (fuera de alcance del producto).

---

## 4. UX y accesibilidad

**Uso con una mano**
- Las acciones principales quedan en la mitad inferior: el botón de iniciar sesión y las secciones.
- "Cerrar sesión" se mantiene al alcance del pulgar al pie de la pantalla principal; con la letra muy grande se propone pasarlo al final de la lista para no reducir el espacio de las secciones.

**Lectura rápida**
- Una idea por pantalla. Títulos cortos en negrita, texto de apoyo en `caption`.

**Animaciones**
- Aparición de pantalla: desvanecimiento y desplazamiento de 8 px en 250 ms.
- Botón pulsado: escala 97 % en 100 ms.
- Aviso de error: aparece en 200 ms.
- Con "reducir animaciones" todo es instantáneo.

**Sesión persistente**
1. Al abrir la app se muestra el logo con un indicador mientras se restaura la sesión (propuesta: agregar texto, ver 5.5).
2. Con sesión válida se entra directo a la pantalla principal.
3. Si la sesión venció, se vuelve al inicio de sesión con el aviso "Tu sesión venció. Inicia sesión de nuevo.".
4. Al cerrar sesión se borra el token y se limpia el estado.

**Mensajes de error accesibles**
- Región en vivo para que el lector de pantalla los anuncie sin mover el foco.
- Ícono y texto, no solo color.
- Texto de error del campo asociado al propio campo.
- Un solo mensaje genérico para credenciales incorrectas: no revela si el usuario existe.

**Letra grande**
- Todas las pantallas se verifican al 150 % y 200 %. Ninguna fila fija ancho: usan texto que se parte por palabras.

---

## 5. Pantallas: wireframes y mockups descritos

Lienzo de referencia: 390 por 844 puntos, vertical, con el degradado de fondo (`#FFD9EA` arriba a blanco abajo). Medidas en puntos.

### 5.1 Inicio de sesión

```
┌──────────────────────────────────┐
│  (barra de estado del sistema)   │
│                                  │
│          [ logo 72 ]             │
│                                  │
│          CheckLizz               │  display, degradado rosa
│     Inventario conectado         │  body, textSecondary
│                                  │
│  ┌────────────────────────────┐  │
│  │ GlassCard                  │  │
│  │ ┌────────────────────────┐ │  │
│  │ │ 👤  Usuario            │ │  │
│  │ └────────────────────────┘ │  │
│  │ ┌────────────────────────┐ │  │
│  │ │ 🔒  Contraseña      👁  │ │  │
│  │ └────────────────────────┘ │  │
│  │                            │  │
│  │ [   Iniciar sesión   ]     │  │  botón principal 56
│  └────────────────────────────┘  │
│                                  │
│  (solo con datos de ejemplo:)    │
│  MODO DE PRUEBA …                │
└──────────────────────────────────┘
```

**Mockup descrito:** fondo con el degradado rosa a blanco. El logo de Moda D' Liz de 72 sobre una pastilla de vidrio (hoy el inicio de sesión no lo muestra, ver D13), centrado a 64 de la parte superior. Debajo, "CheckLizz" en 40, peso 800, con degradado de rosa a ciruela. El subtítulo en `textSecondary`. A 32 de distancia, una tarjeta de vidrio de ancho completo menos 24 por lado, con dos campos de 56 de alto separados 16 y el botón principal a 24 del último campo. El botón lleva el degradado `#D12F86` a `#B8226F` con texto blanco de 16 en negrita.

**Comportamientos:**
- Campos vacíos: debajo de cada campo aparece "Escribe tu usuario" o "Escribe tu contraseña", con ícono, y el foco pasa al primero con error.
- Contraseña con botón de ojo para mostrar u ocultar, con etiqueta "Mostrar contraseña" / "Ocultar contraseña".
- El teclado no tapa el botón: la tarjeta se desplaza.
- La contraseña nunca se guarda ni se ofrece guardarla.

### 5.2 Pantalla principal

```
┌──────────────────────────────────┐
│ [logo]  CheckLizz            🔔 │  encabezado
│                                  │
│ ┌──────────────────────────────┐ │
│ │ Hola,                        │ │
│ │ Mónica Pérez                 │ │  title-lg
│ │ 🪪 Rol: Empleado              │ │
│ │ 🏬 Sucursal: Zacatlán         │ │
│ └──────────────────────────────┘ │
│                                  │
│ Secciones                        │
│ ┌──────────────────────────────┐ │
│ │ 🔍  Buscar prendas         ›  │ │
│ └──────────────────────────────┘ │
│ ┌──────────────────────────────┐ │
│ │ ⌗   Escanear código        ›  │ │
│ └──────────────────────────────┘ │
│ ┌──────────────────────────────┐ │
│ │ ⇄   Mis solicitudes        ›  │ │
│ └──────────────────────────────┘ │
│ ┌──────────────────────────────┐ │
│ │ ?   Ayuda                  ›  │ │
│ └──────────────────────────────┘ │
│                                  │
│ [ ⎋  Cerrar sesión ]             │  secundario, fijo al pie
└──────────────────────────────────┘
```

**Mockup descrito:** encabezado con el logo sobre vidrio de 44, el nombre de la app en rosa a la izquierda y la campana de avisos a la derecha, con contador. Tarjeta de bienvenida de vidrio con el saludo, el nombre y dos filas con ícono ("Rol" y "Sucursal"). Debajo, el rótulo "Secciones" y tarjetas de vidrio de 64 de alto, con ícono violeta a la izquierda, título en `body-lg` y flecha a la derecha. El gerente ve además "Traspasos de mi sucursal". El botón "Cerrar sesión" va al pie, secundario, de ancho completo.

**Comportamientos:**
- Cada tarjeta de sección se activa con un toque y muestra la respuesta de pulsación.
- Con letra grande, el botón de cerrar sesión se mueve al final de la lista.
- La campana muestra el contador y se anuncia como "Notificaciones, N sin leer".
- Una operación con permiso denegado (403) muestra un aviso sin cerrar la sesión.

### 5.3 Aviso para el administrador

```
┌──────────────────────────────────┐
│                                  │
│                                  │
│  ┌────────────────────────────┐  │
│  │          🖥                │  │
│  │      Usa la página web     │  │
│  │                            │  │
│  │ Tu cuenta de administradora│  │
│  │ trabaja desde la página web│  │
│  │ de CheckLizz. Esta app es  │  │
│  │ para empleados y gerentes. │  │
│  │                            │  │
│  │ [ Volver al inicio de      │  │
│  │   sesión ]                 │  │
│  └────────────────────────────┘  │
│                                  │
└──────────────────────────────────┘
```

**Mockup descrito:** tarjeta de vidrio centrada verticalmente, con un ícono de laptop de 48, el título "Usa la página web" en `title-lg`, un texto de tres líneas y un botón principal "Volver al inicio de sesión". Hoy el ícono usa `pink`; la propuesta lo pasa a `info`. Propuesta P3: si el equipo confirma la dirección de la web de la tienda, se muestra en el texto y se agrega un botón secundario "Copiar dirección".

**Comportamientos:**
- No se guarda la sesión del administrador en la app.
- El botón vuelve al inicio de sesión con los campos vacíos.

### 5.4 Estados de error

**Credenciales incorrectas o cuenta desactivada**

```
│ ┌────────────────────────────┐ │
│ │ ⚠  Usuario o contraseña    │ │
│ │    incorrectos.            │ │  fondo danger 12 %, borde danger 60 %
│ └────────────────────────────┘ │
```

Mensaje único, sin revelar si el usuario existe.

**Sin conexión o servicio no disponible**

```
│ ┌────────────────────────────┐ │
│ │ ⚠  No hay conexión. Revisa │ │
│ │    tu internet e inténtalo │ │
│ │    de nuevo.               │ │
│ │               [ Reintentar]│ │
│ └────────────────────────────┘ │
```

El botón "Reintentar" es de texto con área de 48 y color `pinkText`.

**Sin permiso (403)**

Aviso en `warning` con ícono de candado: "No tienes permiso para esta acción." No cierra la sesión.

**Resultado incierto al enviar (venta o traspaso)**

Aviso en `warning`: "No pudimos confirmar si se descontó. Revisa la existencia de la prenda antes de volver a intentarlo." No se reenvía solo.

### 5.5 Estados de carga

- **Botón "Iniciar sesión":** el texto se reemplaza por un indicador circular blanco de 24; el botón queda deshabilitado y los campos también.
- **Restauración de sesión al abrir:** hoy se ve el logo con un indicador rosa debajo. Propuesta (P3): agregar el texto "Abriendo CheckLizz…" y una etiqueta para lectores de pantalla.
- **Listas:** marcadores de posición con la altura final de cada fila, para que no haya saltos al llegar los datos. La foto de una prenda se ve como marcador hasta que llega.

### 5.6 Sesión expirada

```
│ ┌────────────────────────────┐ │
│ │ ⓘ  Tu sesión venció. Inicia│ │
│ │    sesión de nuevo.        │ │  variante información/advertencia
│ └────────────────────────────┘ │
│  (campos de usuario y contraseña)
```

Se muestra dentro de la tarjeta de vidrio del inicio de sesión, arriba de los campos. No tiene botón propio: el formulario ya está listo. Al cerrarse la sesión se cierran las pantallas abiertas y se vuelve a esta.

---

## 6. Reglas de implementación

Para aplicar el rediseño después del 11 de diciembre, en un feature de Spec Kit propio:

1. **Cambios de valores (P1 y P2) en un solo archivo:** `core/theme/app_colors.dart` y `app_theme.dart`. No tocan lógica. Se acompañan de una prueba que calcule el contraste de los pares críticos y falle si baja de 4,5:1 (texto) o 3:1 (componentes).
2. **Tokens nombrados:** crear `core/theme/app_spacing.dart`, `app_radius.dart` y `app_text_styles.dart` con los valores de la sección 3 y reemplazar los números sueltos de las vistas.
3. **Orden de migración:** inicio de sesión, pantalla principal, aviso de administrador y luego el resto de pantallas.
4. **Pruebas:**
   - Las pruebas existentes de ViewModel no deben cambiar.
   - Pruebas de widget al 100 %, 150 % y 200 % de letra, sin desbordes, para cada pantalla migrada (ya existe el patrón en `test/app_test.dart`).
   - Comprobar con "reducir animaciones" activado.
5. **Dispositivo:** revisar en un teléfono Android real con brillo bajo y brillo alto antes de dar por buenos los contrastes.
6. **Sin dependencias nuevas:** no se agregan paquetes de fuentes ni de animación.
7. **Compatibilidad:** ningún cambio altera las llamadas a la API ni el manejo de sesión (`docs/reglas.md`, XIV.5).

---

## 7. Recomendaciones finales

1. **Antes de la entrega (11 de diciembre):** no cambiar el diseño. Los P1 son valores sueltos de bajo riesgo, pero conviene aplicarlos solo si sobra tiempo después de la prueba en el teléfono, y con la prueba de contraste incluida.
2. **Si se aplica algo antes:** hacer solo P1 (botón, ámbar, borde de campos y texto rosa). Son cuatro valores y mejoran la lectura con luz fuerte, que es el caso real en piso de venta.
3. **Después de la entrega:** migrar a tokens nombrados (P2) y evaluar la variante minimalista si algún teléfono de gama baja se siente lento por el desenfoque.
4. **Pendiente de decisión del equipo:**
   - La dirección de la web para el aviso de administrador (P3).
   - Si el administrador puede o no iniciar sesión en la app; hoy se le muestra el aviso.
   - Si se quiere una versión de tema oscuro como segunda opción en el futuro.
5. **Medir en el teléfono:** los contrastes calculados son del color puro. El vidrio al 60 % deja pasar el fondo, así que el valor real varía; se debe confirmar con el dispositivo.

---

## 8. Cambios P1 aplicados y verificación en el teléfono

**Fecha:** 6 de diciembre de 2026. **Dispositivo:** Realme RMX3890, Android 15. **Compilación:** APK de depuración con datos de ejemplo (`USE_MOCK=true`).

### Qué se cambió (solo valores de color, sin tocar la lógica)

| Cambio | Antes | Ahora |
|---|---|---|
| Degradado del botón principal | `#EC5FA8` a `#C72A7F` | `#D12F86` a `#B8226F` |
| Rosa para texto y enlaces (token nuevo `pinkText`) | `#D6338A` | `#B8226F` en botones secundarios, de texto, borde del botón secundario y etiquetas |
| Ámbar de los avisos | `#A86400` | `#8A5000` |
| Borde de los campos | `#E9B3D0` | `#B86A97` |

Se agregó `mobile/test/core/contrast_test.dart`, que falla si el texto baja de 4,5:1 o el borde de los campos de 3:1. Las 457 pruebas de la app pasan y `flutter analyze` no reporta problemas.

### Lo observado en el teléfono

Capturas en `docs/evidencia/sprint-4-movil/diseno-p1/` (sin barra de estado):

1. **Inicio de sesión:** el texto blanco del botón se lee en todo su ancho; el borde de los campos se distingue del fondo; "MODO DE PRUEBA" en ámbar oscuro se lee sin esfuerzo.
2. **Campo con error y foco:** el foco violeta del campo de usuario y el borde rojo del campo con error son claramente distintos. El mensaje "Escribe tu contraseña" lleva el color de error.
3. **Pantalla principal:** "Cerrar sesión" en rosa de texto con borde del mismo tono se lee bien; las insignias y la campana mantienen el rosa de relleno. La fila "Sucursal: Zacatlán" ya no se desborda.

### Pendiente de esa verificación

- Los contrastes con el vidrio al 60 % ya se midieron sobre los píxeles reales del teléfono (sección 10). Lo que no se puede medir con capturas es el efecto del brillo físico de la pantalla; eso solo se juzga a simple vista con luz fuerte.
- No se aplicaron P2 (violeta de foco y cian), que quedan para después de la entrega.

---

## 9. Rediseño minimalista aplicado (6 de diciembre de 2026)

Tras los cambios de color, se aplicó una primera pasada minimalista, solo visual, en las tres pantallas de este documento. No cambia la lógica ni las llamadas a la API. Se mantiene la paleta rosa pastel y blanco.

| Pantalla | Cambio |
|---|---|
| Inicio de sesión | Se agrega el logo de Moda D' Liz sobre una pastilla de vidrio y el título baja de 48 a 40 (resuelve D13) |
| Pantalla principal | Cada sección muestra una flecha a la derecha que indica que se puede abrir |
| Aviso de administrador | El ícono va dentro de un círculo rosa suave, con el rosa de texto |

**Verificación:** 457 pruebas pasan y el análisis no reporta problemas. En el Realme RMX3890 (Android 15) se revisó el inicio de sesión con logo, el estado de error ("Usuario o contraseña incorrectos…"), la pantalla principal con la sesión conservada al reabrir la app y el aviso de administrador. Capturas sin barra de estado en `docs/evidencia/sprint-4-movil/diseno-minimalista/`.

**Sigue pendiente de la propuesta:** escalas nombradas de espaciado y tipografía (P2), violeta de foco y cian (P2), dirección de la web en el aviso de administrador y texto en la pantalla de arranque (P3).

---

## 10. Contraste medido sobre los píxeles reales del teléfono (6 de diciembre de 2026)

Las capturas del Realme RMX3890 ya incluyen el vidrio al 60 % mezclado con el degradado. Se leyó el color de cada fondo en la captura y se calculó el contraste con el color de texto de la app (fórmula de WCAG 2.2). Los colores de fondo son los observados, no los teóricos.

| Par | Contraste | Mínimo | Resultado |
|---|---|---|---|
| Texto principal sobre la tarjeta de bienvenida (`#FDE9F3`) | 13,98:1 | 4,5:1 | Cumple |
| Texto principal sobre el fondo rosa de arriba (`#FFDBEB`) | 12,79:1 | 4,5:1 | Cumple |
| Texto secundario sobre la tarjeta de bienvenida | 6,31:1 | 4,5:1 | Cumple |
| Texto secundario sobre la tarjeta de sección (`#FDECF5`) | 6,44:1 | 4,5:1 | Cumple |
| Texto secundario sobre el fondo rosa de arriba | 5,77:1 | 4,5:1 | Cumple |
| Texto secundario sobre la tarjeta de inicio de sesión (`#FDF0F7`) | 6,61:1 | 4,5:1 | Cumple |
| Ámbar sobre la tarjeta "Modo de prueba" (`#FDF2F7`) | 5,95:1 | 4,5:1 | Cumple |
| Rosa de texto sobre el botón "Cerrar sesión" (`#FFFEFE`) | 5,97:1 | 4,5:1 | Cumple |
| Rosa de texto sobre el fondo rosa de arriba | 4,74:1 | 4,5:1 | Cumple |
| Blanco sobre el botón principal, extremo izquierdo (`#D02F85`) | 4,74:1 | 4,5:1 | Cumple |
| Blanco sobre el botón principal, extremo derecho (`#B92270`) | 5,96:1 | 4,5:1 | Cumple |
| Borde del campo (`#B86A97`) contra su relleno (`#FEF9FC`) | 3,64:1 | 3:1 | Cumple |
| Borde del campo contra la tarjeta | 3,42:1 | 3:1 | Cumple |

**Conclusión:** con el vidrio, los fondos reales quedan más claros que el rosa puro, así que los contrastes reales son iguales o mejores que los teóricos de la sección 3. El caso más ajustado es el rosa de texto sobre el fondo rosa de arriba (4,74:1); conviene no usarlo para texto pequeño sobre esa zona.

**Límite de la medición:** una captura no refleja el brillo físico de la pantalla ni el reflejo del sol. Para eso hace falta mirar el teléfono con luz fuerte.

---

## 11. Adaptación de las imágenes de ejemplo (6 de diciembre de 2026)

Se tomaron como referencia dos imágenes de la carpeta `ejemplos/` (una app de rifas en rosa pastel y una tienda de moda en lavanda). Se conservó la paleta rosa pastel y blanco de `docs/reglas.md`, y se descartó todo lo que no aplica: precios, carrito, pago, contadores de rifas y tarjetas de crédito. Solo cambia lo visual; no cambia la lógica ni las llamadas a la API.

| Pantalla | Cambio |
|---|---|
| Principal | Buscador en píldora y accesos en cuadrícula de dos columnas, con el ícono en un círculo rosa suave. Sin logo: solo el nombre "CheckLizz" |
| Inicio de sesión | Sin logo sobre el nombre de la app |
| Resultados de búsqueda | Tarjetas de prenda en dos columnas, con la foto arriba, el nombre y la existencia |
| Ficha de prenda | Foto a lo ancho y botones "Descontar piezas" y "Solicitar traspaso" fijos al pie |
| Venta | Botones − y + junto a la cantidad (mínimo 1) |
| Logo e ícono | Logo nuevo con transparencia (sin fondo). Ícono adaptativo de Android con el logo dentro de la zona segura |

**No se adoptó:** la barra inferior con botón central (repetiría los accesos de la pantalla principal) ni la selección de tallas y colores con chips (la ficha muestra la existencia por sucursal, no es un selector).

**Verificación:** 457 pruebas pasan y el análisis no reporta problemas. Se revisaron la pantalla principal, la búsqueda, la ficha y el inicio de sesión en el Realme RMX3890. También se comprobó en el teléfono el contador de la hoja de venta: con dos toques en "+" la cantidad pasa a 2 y se habilita "Continuar".

## 12. Barra inferior, registro y contraseñas (wireframes 1.jpg y 2.jpg)

- **Barra inferior de vidrio** (estilo 02 de `2.jpg`): se probó y se retiró; sus accesos pasaron al menú lateral. Contenía: Buscar, Escanear, Solicitudes y Ayuda (y Sucursal para el gerente). Cada botón mide al menos 56 px de alto, lleva ícono y etiqueta corta, y la letra ampliada se limita a 130 % solo dentro de la barra. El nombre completo de cada acceso queda como ayuda emergente y para lectores de pantalla.
- **Inicio de sesión** (`1.jpg`): enlaces «¿Olvidaste tu contraseña?» y «Solicitar una cuenta».
- **Solicitar una cuenta** no crea la cuenta: envía una solicitud que la administradora aprueba en la web (regla XIII.5).
- **Olvidé mi contraseña** avisa a la administradora; la respuesta es la misma exista o no el usuario.
- **Cambiar contraseña**: con indicadores de requisitos (8 caracteres, una mayúscula, un número) que usan ícono además del color. Si la cuenta tiene contraseña temporal, es obligatorio y solo se puede cerrar sesión. Al terminar se cierra la sesión.
- Funciona con repositorio simulado (`demo.temporal` para probar). El contrato propuesto para la API está en `docs/propuesta-contrasenas.md`.
- **Menú lateral** (ícono ☰ en la pantalla principal): contiene las secciones, «Cambiar contraseña» y «Cerrar sesión». Sustituye al botón de cerrar sesión que estaba en el cuerpo de la pantalla.
- **Pantalla principal sin barra inferior:** tras el buscador muestra «Mis últimas solicitudes» (3 más recientes con su estado) y «Avisos recientes» (3 sin leer), cada una con «Ver todas/todos». Las filas miden al menos 56 px y cada tarjeta maneja cargando, vacío y error con reintento.
