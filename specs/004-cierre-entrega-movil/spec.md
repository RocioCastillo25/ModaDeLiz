# Especificación: Pulido, validación y entrega de la app móvil

**Rama propuesta**: `feature/mobile-cierre-entrega`  
**Creada**: 2026-12-06  
**Estado**: Borrador  
**Entrada**: `docs/sprint-4.md` y acuerdos de cierre registrados en GitHub al 6 de diciembre de 2026.

## Aclaraciones

### Sesión 2026-12-06

- **Stock bajo en móvil**: Sí. La ficha mostrará una señal con texto e ícono según el umbral de la existencia.
- **iPhone**: No se requiere compilar ni validar en esta entrega; se documentará como pendiente por falta de equipo Mac.
- **Distribución Android**: Se entregará el APK de forma directa (archivo copiado al teléfono), junto con instrucciones de instalación. *(Ajustado el 2026-12-06: sustituye al enlace directo privado, porque la entrega es local.)*
- **Conexión del APK de entrega**: La entrega es local: el sistema corre con Docker Compose en una computadora de la tienda y el APK de depuración se conecta por HTTP con la IP de esa computadora, dentro de la red de la tienda. No hay HTTPS, certificados ni firma de distribución. *(Ajustado el 2026-12-06: sustituye al HTTPS privado, por la decisión de entrega local.)*

## Escenarios de usuario y pruebas

### Historia 1 — Usar la app con el sistema real (Prioridad: P1)

Como empleado o gerente, quiero consultar y actualizar inventario y traspasos con el sistema real para trabajar con información vigente en mi sucursal.

**Por qué esta prioridad**: Sin conexión funcional con el entorno de entrega, las funciones principales no sirven para el uso cotidiano.

**Prueba independiente**: Iniciar sesión con cuentas de prueba de empleado y gerente, buscar una prenda, abrir su ficha y recorrer las operaciones autorizadas. Confirmar que los datos mostrados corresponden al servicio real y que se respetan los permisos de cada rol.

**Escenarios de aceptación**:

1. **Dado** que el servicio está disponible y el usuario tiene una cuenta válida, **Cuando** inicia sesión y consulta el inventario, **Entonces** ve datos del sistema real y no datos de demostración.
2. **Dado** que un gerente o empleado intenta una acción fuera de su permiso, **Cuando** el sistema la rechaza, **Entonces** la app informa que no tiene permiso y conserva la sesión.
3. **Dado** que un usuario realiza un cambio aceptado, **Cuando** vuelve a consultar la información, **Entonces** ve el resultado confirmado por el sistema.

---

### Historia 2 — Recuperarse de errores de conexión y sesión (Prioridad: P1)

Como empleado, quiero entender qué ocurrió cuando falla una operación para saber si puedo reintentar sin duplicar cambios.

**Por qué esta prioridad**: En el piso de venta una falla no debe dejar al usuario sin orientación ni provocar operaciones repetidas.

**Prueba independiente**: Simular falta de conexión, servicio no disponible, demora, sesión vencida, falta de permisos y existencia insuficiente en consultas y operaciones de escritura.

**Escenarios de aceptación**:

1. **Dado** que no hay conexión, **Cuando** el usuario consulta o intenta modificar datos, **Entonces** recibe un mensaje comprensible, las modificaciones no se envían y las consultas recuperables ofrecen reintento.
2. **Dado** que el servicio no responde dentro del tiempo esperado, **Cuando** vence la espera, **Entonces** la app muestra un error recuperable y permite reintentar.
3. **Dado** que la sesión vence, **Cuando** el servicio rechaza una petición, **Entonces** la app vuelve al inicio de sesión, informa el motivo y conserva el contexto no sensible cuando sea posible; no repite automáticamente una modificación.
4. **Dado** que el servicio rechaza una venta por existencia insuficiente, **Cuando** la app recibe la respuesta, **Entonces** comunica la existencia vigente y no presenta el cambio como exitoso.

---

### Historia 3 — Completar tareas con fluidez y accesibilidad (Prioridad: P2)

Como empleado, quiero buscar, escanear y consultar prendas con rapidez y claridad para atender al cliente sin demoras evitables.

**Por qué esta prioridad**: El sistema se usa durante la atención en tienda y en dispositivos móviles de distintas capacidades.

**Prueba independiente**: En un dispositivo Android representativo, realizar búsquedas, abrir fichas, escanear códigos y desplazarse por listas extensas; repetir con texto ampliado y reducción de movimiento activada.

**Escenarios de aceptación**:

1. **Dado** que el usuario busca una prenda o escanea su etiqueta, **Cuando** hay conexión y el artículo existe, **Entonces** llega a la ficha sin bloqueos ni esperas prolongadas.
2. **Dado** que la ficha carga una imagen, **Cuando** la imagen tarda en llegar, **Entonces** el resto del contenido sigue siendo utilizable y hay una representación temporal adecuada.
3. **Dado** que el usuario amplía el texto del dispositivo o reduce el movimiento, **Cuando** navega por los flujos principales, **Entonces** el contenido sigue siendo legible y la interfaz respeta esa preferencia.

---

### Historia 4 — Consultar existencias bajas desde la ficha (Prioridad: P2)

Como empleado, quiero identificar existencias bajas en la ficha para avisar a mi gerente a tiempo.

**Por qué esta prioridad**: Una señal contextual ayuda a prevenir faltantes y la decisión de incluirla en la app ya fue confirmada.

**Prueba independiente**: Con una prenda que tenga cantidades por encima, en y por debajo del umbral, revisar la ficha de cada sucursal y verificar la señal acordada.

**Escenarios de aceptación**:

1. **Dado** que una cantidad está en o por debajo del umbral, **Cuando** el usuario abre la ficha, **Entonces** ve una señal con texto e ícono, no dependiente solo del color.
2. **Dado** que la cantidad supera el umbral, **Cuando** el usuario abre la ficha, **Entonces** no se muestra la señal de existencia baja.

---

### Historia 5 — Aprender a usar e instalar la app (Prioridad: P1)

Como empleado o dueña, quiero una guía breve e instrucciones de instalación para comenzar a usar la app con poca capacitación.

**Por qué esta prioridad**: La entrega debe poder instalarse y utilizarse en las sucursales sin depender del equipo de desarrollo.

**Prueba independiente**: Una persona que no participó en el desarrollo consulta la ayuda, identifica cómo buscar, escanear, descontar y solicitar un traspaso, e instala y abre la versión entregada siguiendo las instrucciones.

**Escenarios de aceptación**:

1. **Dado** que el usuario abre la ayuda, **Cuando** consulta las tareas principales, **Entonces** encuentra pasos breves para buscar, escanear, descontar y solicitar un traspaso, además de la versión instalada.
2. **Dado** que una persona recibe el instalable y las instrucciones acordadas, **Cuando** sigue los pasos, **Entonces** puede instalar y abrir la app en un dispositivo Android compatible.
3. **Dado** que la entrega se valida, **Cuando** la dueña revisa el flujo principal, **Entonces** puede completar las tareas acordadas y registrar su aceptación o los hallazgos pendientes.

---

### Casos límite

- El dispositivo pierde conexión mientras se carga una ficha o se envía una modificación.
- Una petición tarda más de lo permitido o el servicio no está disponible.
- La sesión vence durante una consulta o una modificación; repetir una modificación automáticamente podría duplicarla.
- El usuario recibe un 403, un 409 de existencia insuficiente o una respuesta inesperada.
- Una imagen no está disponible, es lenta o falla su carga.
- La lista contiene muchos resultados o el usuario usa texto de sistema ampliado.
- La cantidad está exactamente en el umbral de alerta; se considera baja porque la regla es inclusiva (`cantidad <= umbral`).
- El dispositivo no dispone de cámara, notificaciones push o servicios necesarios para la plataforma.
- No se cuenta con un equipo Mac para validar una compilación de iPhone.
- La instalación fuera de una tienda requiere habilitar permisos del sistema; los pasos dependen del método de distribución elegido.

## Requisitos

### Requisitos funcionales

- **FR-001**: La versión de entrega DEBE utilizar el sistema real y no mostrar datos de demostración como si fueran datos de tienda.
- **FR-002**: La persona responsable DEBE poder configurar el destino del sistema para la compilación de entrega sin cambiar los flujos de usuario; API e identidad DEBEN ser accesibles desde los teléfonos por la red local mediante la IP de la computadora de la tienda.
- **FR-003**: La app DEBE verificar el inicio de sesión y los permisos con cuentas de prueba representativas de los roles que tienen acceso a la app.
- **FR-004**: Las pantallas que consultan información DEBEN comunicar los estados de carga, contenido vacío, contenido disponible y error, según corresponda.
- **FR-005**: Los errores de conexión y disponibilidad DEBEN explicarse en español y ofrecer reintento cuando sea seguro.
- **FR-006**: La app DEBE distinguir los casos de falta de conexión, servicio no disponible, sesión vencida, falta de permisos y existencia insuficiente mediante mensajes apropiados.
- **FR-007**: Las peticiones DEBEN tener un límite de espera de 10 segundos para conectar y 15 segundos para recibir respuesta; al exceder el límite aplicable, la app DEBE finalizar la espera y comunicar que se puede reintentar de forma segura.
- **FR-008**: Sin conexión, la app DEBE avisar al usuario y bloquear las acciones que modifican datos.
- **FR-009**: Una sesión vencida DEBE conducir al inicio de sesión. La app DEBE conservar el contexto no sensible cuando sea posible y NO DEBE repetir automáticamente una modificación cuyo resultado sea incierto.
- **FR-010**: Una respuesta de falta de permisos NO DEBE cerrar la sesión; una existencia insuficiente DEBE mostrar la cantidad vigente que informe el servicio.
- **FR-011**: La carga de imágenes NO DEBE impedir el uso del resto de la ficha y DEBE mostrar una representación temporal o alternativa cuando falle.
- **FR-012**: Los flujos de búsqueda, ficha, escáner y listas DEBEN funcionar de forma fluida en un dispositivo Android representativo, sin bloqueos perceptibles durante las pruebas de aceptación.
- **FR-013**: La interfaz DEBE respetar el tamaño de texto del sistema, mantener legibles los flujos principales y respetar la preferencia de reducir movimiento.
- **FR-014**: La ficha DEBE mostrar una señal de existencia baja cuando la cantidad sea igual o inferior al umbral informado, con texto e ícono y sin depender solo del color.
- **FR-015**: La guía dentro de la app DEBE explicar brevemente cómo buscar, escanear, descontar y solicitar un traspaso, y mostrar la versión instalada.
- **FR-016**: La entrega DEBE incluir un instalable Android y pasos de instalación adecuados al medio de distribución acordado.
- **FR-017**: La entrega DEBE documentar que iPhone queda pendiente por falta de un equipo Mac para compilar y validar; no se exige una compilación iOS en este cierre.
- **FR-018**: La entrega DEBE proporcionar el instalable Android de forma directa (archivo copiado al teléfono) e incluir instrucciones claras para instalarlo.
- **FR-019**: La prueba de aceptación DEBE recorrer, con el sistema real, inicio de sesión, búsqueda, escáner, ficha, venta, traspaso, avisos y cierre de sesión, con los roles aplicables.
- **FR-020**: La prueba de aceptación DEBE verificar que una modificación de inventario confirmada se refleja al consultar el mismo inventario desde otra sesión con permiso para ver la sucursal afectada, y que dos ventas concurrentes de la última pieza sobre el mismo inventario no dejan existencia negativa.
- **FR-021**: La entrega DEBE incluir resultados de regresión de las funcionalidades anteriores y evidencia del recorrido de aceptación en dispositivos reales o emuladores acordados.
- **FR-022**: La dueña DEBE poder revisar el instalable y registrar aceptación o hallazgos antes del cierre del proyecto.
- **FR-023**: La app NO DEBE incorporar modo sin conexión, precios, gestión de usuarios ni reportes; esas funciones quedan fuera del alcance móvil.

### Entidades clave

- **Usuario**: persona autenticada con rol y sucursal asignada.
- **Prenda e inventario**: artículo y cantidades por sucursal, talla y color, con umbral de existencia baja cuando esté disponible.
- **Venta**: modificación de inventario realizada por un usuario en su sucursal.
- **Traspaso**: solicitud entre sucursales con estado y detalle de prendas.
- **Aviso**: mensaje para el usuario asociado a un cambio de estado, que puede abrir el detalle de un traspaso.
- **Versión de entrega**: versión instalable que se prueba, distribuye y valida con la dueña.

## Criterios de éxito

### Resultados medibles

- **SC-001**: El 100 % de los recorridos de aceptación con cuentas válidas muestra información del sistema real y no datos de demostración.
- **SC-002**: El 100 % de los casos de error de conexión, demora, sesión vencida, falta de permisos y existencia insuficiente produce el mensaje y comportamiento definidos, sin mostrar detalles técnicos.
- **SC-003**: En una red Wi-Fi estable y un dispositivo Android representativo identificado, al menos 19 de 20 operaciones de búsqueda y apertura de ficha muestran contenido utilizable o un error recuperable en 5 segundos o menos; durante la prueba la interfaz permanece interactiva y no queda sin resultado ni estado visible.
- **SC-004**: En el recorrido de aceptación, la app permite completar búsqueda, escaneo, consulta, venta y seguimiento de un traspaso sin pasos que requieran datos de demostración.
- **SC-005**: En el ensayo de dos ventas concurrentes de la última pieza, la existencia final nunca es negativa y la app comunica el resultado real de cada operación.
- **SC-006**: El 100 % de las tareas de búsqueda, escaneo, venta y solicitud de traspaso descritas en la guía se encuentra en la ayuda dentro de la app.
- **SC-007**: La versión Android de entrega se instala y abre en todos los dispositivos de prueba acordados, y la dueña puede completar el recorrido principal o registrar claramente los bloqueos encontrados.
- **SC-008**: Los usuarios de prueba completan los escenarios principales sin ayuda del equipo en al menos 4 de cada 5 intentos.
- **SC-009**: La regresión de las funcionalidades entregadas en los Sprints 1–3 no presenta fallos bloqueantes en los recorridos de aceptación.

## Supuestos

- El alcance de este feature es exclusivamente la app móvil; no se modificarán la API, la infraestructura ni la web desde esta especificación.
- El inicio de sesión, búsqueda, ficha, escáner y ventas forman parte de la base existente. Los recorridos de traspasos y avisos del Sprint 3 deben estar integrados en `develop` antes de ejecutar su aceptación del Sprint 4; este Sprint puede corregir defectos necesarios, pero no reimplementará esas funcionalidades.
- El sistema de entrega se ejecuta en una computadora de la tienda con Docker Compose y es accesible desde los teléfonos por la red local mediante HTTP; no requiere dominio, Cloudflare Tunnel, HTTPS ni certificados. Los responsables de infraestructura y API deben dejar una IP estable, el firewall abierto y el emisor del token aceptado.
- El servicio aplica las reglas de permisos, concurrencia y existencia no negativa; la app presenta sus respuestas y no sustituye esas reglas.
- Android es la plataforma obligatoria para la entrega. La decisión de compilar también para iPhone está pendiente.
- Los datos y credenciales usados en aceptación son cuentas de prueba autorizadas; no se incorporan secretos ni datos personales en el repositorio.
- La señal de existencia baja se mostrará en la ficha; su umbral proviene de la información que entrega el sistema.
- El instalable es un APK de depuración que se entrega de forma directa a las personas autorizadas por el equipo; no hay enlace de descarga.
- El push y el registro de dispositivos pertenecen al trabajo iniciado en el Sprint 3; para este cierre se verificará solo si la configuración de mensajería y el dispositivo de prueba están disponibles. Los avisos dentro de la app siguen siendo el canal mínimo de aceptación.
