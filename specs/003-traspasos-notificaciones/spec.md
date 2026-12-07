# Especificación de la funcionalidad: Traspasos y notificaciones

**Rama de la funcionalidad**: `feature/mobile-traspasos-notificaciones` (carpeta de especificación `003-traspasos-notificaciones`)

**Creado**: 2026-12-03

**Estado**: Borrador

**Entrada**: Descripción del usuario: "Sprint 3 de la app móvil: solicitar traspasos desde la ficha, ver mis solicitudes y su detalle, recibir avisos de cambio de estado y ver los traspasos de mi sucursal", con apoyo en `docs/sprint-3.md` y en el contrato real de `docs/openapi.yaml` de `develop`.

## Aclaraciones

### Sesión 2026-12-06

- Q: Para la entrega local (demo en la computadora de la tienda), ¿se monta el proyecto de Firebase para el push? → A: No. Se entrega solo con avisos dentro de la app; el push queda pendiente. Se acordó con el equipo (Karol) y se activará si el profe lo pide: el servidor ya está listo y la app conserva su lógica de push. **Esto aplaza FR-030 y SC-009**, que ya no se exigen en esta entrega.

### Sesión 2026-12-03

- Q: ¿Puede el gerente aprobar, rechazar, marcar "en camino" o marcar "recibido" un traspaso desde la app, o en la app solo puede verlos? → A: Solo ver: el gerente consulta los traspasos de su sucursal y su detalle; todas las acciones sobre el estado se hacen en la web.
- Q: ¿Los avisos de cambio de estado se muestran solo dentro de la app, o también deben llegar como notificaciones del teléfono (push) aunque la app esté cerrada? → A: Dentro de la app y también push. Los avisos dentro de la app son la base y siempre funcionan; el push depende de un servicio externo y de cambios en el servidor (ver Supuestos y Dependencias).
- Q: ¿Una solicitud de traspaso puede incluir varias tallas y colores de la misma prenda, o solo una combinación por solicitud? → A: Varias combinaciones de talla y color de la misma prenda en una sola solicitud, con una lista para agregar y quitar. Todas las líneas se piden a la misma sucursal de origen y no se repite la misma combinación.

## Escenarios de usuario y pruebas *(obligatorio)*

### Historia de usuario 1 - Solicitar piezas a otra sucursal desde la ficha (Prioridad: P1)

Como empleado, quiero solicitar desde la ficha de una prenda las piezas que me faltan a otra sucursal que sí las tiene, para atender al cliente sin llamar ni escribir por WhatsApp.

**Por qué esta prioridad**: Es la función central del sprint y la que sustituye al acuerdo de palabra. Sin solicitudes no hay nada que seguir ni avisar.

**Prueba independiente**: Con un usuario de ejemplo, abrir la ficha de una prenda, tocar "Solicitar traspaso", elegir talla y color, una sucursal de origen con existencia y una cantidad, confirmar y comprobar que la solicitud queda registrada como "Solicitado".

**Escenarios de aceptación**:

1. **Dado** que el empleado está en una ficha con existencia en otras sucursales, **Cuando** toca "Solicitar traspaso", **Entonces** se abre un formulario con la prenda, la elección de la sucursal de origen y una lista de piezas (talla, color y cantidad) a la que puede agregar líneas.
2. **Dado** que eligió una sucursal de origen, **Cuando** agrega una línea, **Entonces** solo puede elegir las combinaciones de talla y color que esa sucursal tiene en existencia, con la cantidad que muestra, y nunca puede elegir su propia sucursal como origen.
2b. **Dado** que ya agregó una combinación de talla y color, **Cuando** intenta agregarla otra vez, **Entonces** no se repite: se le indica que ya está en la lista y puede cambiar su cantidad.
2c. **Dado** que tiene varias líneas, **Cuando** quita una, **Entonces** desaparece de la lista; y no se puede enviar una solicitud sin al menos una línea ni con más de las que el servicio acepta.
2d. **Dado** que cambia la sucursal de origen con líneas ya agregadas, **Cuando** lo hace, **Entonces** se le avisa que la lista se vacía porque cada origen tiene sus propias existencias, y debe confirmarlo.
3. **Dado** que escribe en alguna línea una cantidad vacía, cero, negativa o no entera, **Cuando** intenta continuar, **Entonces** no se envía nada y se indica en qué línea está el problema.
4. **Dado** que pide más piezas de las que muestra el origen en una línea, **Cuando** escribe la cantidad, **Entonces** ve un aviso con la existencia visible, pero puede enviarla porque la decisión es del servicio.
5. **Dado** que los datos son válidos, **Cuando** pulsa continuar, **Entonces** se le pide confirmar mostrando la prenda, todas las líneas (talla, color y cantidad), la sucursal de origen y su propia sucursal como destino.
6. **Dado** que confirma, **Cuando** el servicio acepta la solicitud, **Entonces** ve que quedó registrada en estado "Solicitado" y puede abrir su detalle o volver a la ficha.
7. **Dado** que el servicio rechaza la solicitud por existencia insuficiente, **Cuando** responde, **Entonces** ve la existencia vigente del origen, no se crea nada (ni siquiera las líneas que sí alcanzaban) y puede corregir las cantidades.
8. **Dado** que el envío está en curso, **Cuando** toca de nuevo el botón, **Entonces** no se crea una segunda solicitud.
9. **Dado** que no hay conexión, **Cuando** intenta enviar, **Entonces** recibe un aviso y no se intenta la operación.
10. **Dado** que ninguna otra sucursal tiene piezas de la prenda, **Cuando** abre "Solicitar traspaso", **Entonces** ve un mensaje claro de que no hay existencia en otras sucursales.

---

### Historia de usuario 2 - Ver mis solicitudes y su detalle (Prioridad: P1)

Como empleado, quiero ver la lista de mis solicitudes con su estado y abrir el detalle de cada una, para saber cuándo llegará la mercancía.

**Por qué esta prioridad**: Cierra el ciclo de la solicitud: sin verla, el empleado no sabe si fue aprobada o está en camino.

**Prueba independiente**: Con solicitudes de ejemplo en los 5 estados, abrir "Mis solicitudes", filtrar por estado, abrir una y comprobar prenda, cantidad, sucursales y estado con texto e ícono.

**Escenarios de aceptación**:

1. **Dado** que el empleado entra a "Mis solicitudes", **Cuando** carga la lista, **Entonces** ve solo las solicitudes que él hizo, de la más reciente a la más antigua, cada una con prenda, cantidad, sucursal de origen, estado y fecha.
2. **Dado** que elige un estado en el filtro, **Cuando** se aplica, **Entonces** la lista muestra solo las solicitudes en ese estado y se puede quitar el filtro.
3. **Dado** que no tiene solicitudes, **Cuando** abre la lista, **Entonces** ve un mensaje claro de que aún no ha solicitado ninguna.
4. **Dado** que falla la consulta, **Cuando** termina el intento, **Entonces** ve un aviso sin detalles técnicos y un botón para reintentar.
5. **Dado** que abre una solicitud, **Cuando** se muestra su detalle, **Entonces** ve prenda, talla, color y cantidad, sucursal de origen y de destino, quién la solicitó, quién la aprobó si ya se aprobó, fecha de solicitud, fecha de la última actualización y el estado actual con texto e ícono propios.
6. **Dado** que la lista o el detalle están abiertos, **Cuando** jala hacia abajo para actualizar, **Entonces** se vuelven a pedir los datos y se muestra el estado vigente.
7. **Dado** que la solicitud ya no existe o no es suya, **Cuando** intenta abrirla, **Entonces** ve que no se encontró y puede volver.

---

### Historia de usuario 3 - Recibir avisos cuando cambia el estado (Prioridad: P1)

Como empleado, quiero recibir un aviso cuando mi solicitud cambia de estado, para enterarme sin tener que preguntar.

**Por qué esta prioridad**: Es el valor de seguimiento del sprint y reduce las llamadas y los mensajes. Los avisos ya los genera el servicio; la app solo debe consultarlos y mostrarlos.

**Prueba independiente**: Con avisos de ejemplo (leídos y no leídos), ver el indicador con el número de no leídos, abrir el centro de avisos, tocar uno y comprobar que abre el detalle del traspaso y deja de contar como no leído.

**Escenarios de aceptación**:

1. **Dado** que el empleado tiene avisos sin leer, **Cuando** abre la app, **Entonces** ve en la pantalla principal un indicador con la cantidad de avisos sin leer.
2. **Dado** que la app está abierta o vuelve a primer plano, **Cuando** pasa un momento o regresa, **Entonces** el indicador se actualiza sin que tenga que hacer nada.
3. **Dado** que abre el centro de notificaciones, **Cuando** se carga, **Entonces** ve la lista de avisos, los más recientes primero, con mensaje y fecha, y los no leídos se distinguen con texto o ícono, no solo con color.
4. **Dado** que toca un aviso, **Cuando** se abre, **Entonces** va al detalle del traspaso relacionado y el aviso queda leído.
5. **Dado** que toca "Marcar todo como leído", **Cuando** se confirma, **Entonces** el indicador queda en cero.
6. **Dado** que un mismo cambio de estado ya se mostró, **Cuando** se vuelve a consultar, **Entonces** no aparece un segundo aviso del mismo cambio.
7. **Dado** que un aviso no tiene traspaso relacionado, **Cuando** lo toca, **Entonces** solo queda leído y no se abre ningún detalle.
8. **Dado** que no hay avisos, **Cuando** abre el centro, **Entonces** ve un mensaje claro de que no tiene avisos.
9. **Dado** que falla la consulta de avisos, **Cuando** termina el intento, **Entonces** el indicador no muestra un número falso y el centro permite reintentar.
10. **Dado** que el empleado inició sesión por primera vez en el teléfono, **Cuando** llega a la pantalla principal, **Entonces** se le explica para qué sirven los avisos del teléfono y, si acepta, el sistema le pide el permiso de notificaciones; si lo niega, la app sigue mostrando los avisos dentro de ella.
11. **Dado** que la app está cerrada o en segundo plano y la solicitud del empleado cambia de estado, **Cuando** el servicio envía el aviso, **Entonces** el teléfono muestra una notificación con el mensaje del cambio.
12. **Dado** que toca la notificación del teléfono, **Cuando** se abre la app, **Entonces** va al detalle del traspaso relacionado y el aviso queda leído; si la sesión no está vigente, primero inicia sesión.
13. **Dado** que el empleado cierra sesión, **Cuando** lo hace, **Entonces** el teléfono deja de recibir avisos de esa cuenta.

---

### Historia de usuario 4 - Ver los traspasos de mi sucursal como gerente (Prioridad: P3)

Como gerente, quiero ver los traspasos donde mi sucursal es origen o destino, para estar al tanto de la mercancía que sale y llega.

**Por qué esta prioridad**: Es útil pero no bloquea al empleado y su alcance en la app (solo lectura o con acciones) está por confirmar. La aprobación se hace en la web.

**Prueba independiente**: Con un usuario gerente de ejemplo, abrir "Traspasos de mi sucursal" y comprobar que lista traspasos con la sucursal como origen o como destino, con su estado.

**Escenarios de aceptación**:

1. **Dado** que el usuario es gerente, **Cuando** abre "Traspasos de mi sucursal", **Entonces** ve los traspasos donde su sucursal es origen o destino, con estado, prenda, cantidad, sucursales y fecha, y puede filtrar por estado.
2. **Dado** que toca uno, **Cuando** se abre, **Entonces** ve el mismo detalle que en "Mis solicitudes".
3. **Dado** que el usuario es empleado, **Cuando** mira la pantalla principal, **Entonces** no ve el acceso a los traspasos de la sucursal.
4. **Dado** que el gerente solicita un traspaso desde la ficha, **Cuando** abre "Mis solicitudes", **Entonces** ve las suyas separadas de las de su sucursal.
5. **Dado** que el gerente abre el detalle de un traspaso de su sucursal, **Cuando** lo mira, **Entonces** no hay botones para aprobar, rechazar, enviar ni recibir; solo se muestra el estado, y se le indica que esas acciones se hacen en la página web.

---

### Casos límite

- La sucursal propia nunca es origen de una solicitud; si la existencia de la prenda solo está en la propia sucursal, se informa que no hay otra con piezas.
- La existencia de un origen cambió entre que se abrió la ficha y se envió: el servicio la rechaza, la app informa la existencia vigente y no crea la solicitud.
- Una solicitud repite la misma talla y color de la prenda: no se permite repetir esa combinación en una misma solicitud.
- Solo algunas líneas alcanzan en el origen: el servicio rechaza toda la solicitud; la app informa la existencia vigente y no crea una parte de ella.
- Las solicitudes de varias prendas distintas en una sola solicitud quedan fuera: cada solicitud se hace desde la ficha de una prenda.
- La lista de traspasos es larga: se muestra por bloques y el servicio entrega como máximo las 200 más recientes.
- El estado cambia mientras el detalle está abierto: al actualizar se ve el estado vigente.
- La sesión vence con una pantalla abierta: se renueva sola o se regresa al inicio de sesión (Sprint 2).
- Un aviso apunta a un traspaso que ya no es visible para el usuario: se informa que no se encontró.
- Sin conexión: se avisa y se bloquea enviar; consultar muestra el aviso con reintento.
- El administrador no entra a la app (decisión del Sprint 1), por lo que no se contempla.
- El estado "Rechazado" no incluye motivo, porque el servicio no lo entrega; solo se muestra el estado.

## Requisitos *(obligatorio)*

### Requisitos funcionales

- **FR-001**: La ficha MUST ofrecer la acción "Solicitar traspaso" habilitada, que sustituye al botón deshabilitado del Sprint 2.
- **FR-002**: El formulario de solicitud MUST permitir elegir la sucursal de origen y armar una lista de una o más líneas de la misma prenda, cada una con talla, color y cantidad, que se pueden agregar y quitar.
- **FR-003**: Las sucursales de origen ofrecidas MUST ser solo las que tienen piezas de la prenda y MUST excluir la sucursal del usuario; las combinaciones de talla y color que se pueden agregar MUST ser solo las que el origen elegido tiene en existencia.
- **FR-004**: La cantidad de cada línea MUST ser un entero positivo; cualquier otro valor impide continuar.
- **FR-036**: La lista MUST NO repetir la misma combinación de talla y color, MUST tener al menos una línea para poder enviarse y MUST respetar el máximo de líneas que acepta el servicio; todas las líneas de una solicitud van a la misma sucursal de origen.
- **FR-005**: Si la cantidad de una línea supera la existencia visible del origen, la app MUST avisarlo sin bloquear el envío; la decisión es del servicio.
- **FR-006**: Antes de enviar, la app MUST pedir confirmación mostrando la prenda, todas las líneas (talla, color y cantidad), el origen y el destino.
- **FR-007**: La sucursal de destino MUST ser la del usuario autenticado, tomada de la sesión, nunca de un campo editable.
- **FR-008**: Al aceptarse la solicitud, la app MUST confirmar que quedó en estado "Solicitado" y ofrecer abrir su detalle.
- **FR-009**: Si el servicio rechaza la solicitud por existencia insuficiente, la app MUST informar la existencia vigente del origen y no crear nada.
- **FR-010**: El botón de envío MUST deshabilitarse mientras la operación está en curso, y sin conexión la app MUST avisar y no intentar el envío.
- **FR-011**: "Mis solicitudes" MUST mostrar solo las solicitudes del usuario autenticado, de la más reciente a la más antigua, con prenda, cantidad, origen, estado y fecha.
- **FR-012**: "Mis solicitudes" MUST permitir filtrar por estado y quitar el filtro.
- **FR-013**: Las listas MUST mostrar los estados cargando, con datos, vacío y error con botón de reintentar, y MUST poder actualizarse con el gesto de jalar.
- **FR-014**: El detalle de un traspaso MUST mostrar prenda, talla, color y cantidad, origen y destino, solicitante, aprobador cuando exista, fechas de solicitud y de última actualización, y el estado con texto e ícono propios.
- **FR-015**: Los cinco estados (Solicitado, Aprobado, Rechazado, En camino y Recibido) MUST distinguirse con texto e ícono además del color.
- **FR-016**: La app NO MUST cambiar el estado de un traspaso: solo lo muestra.
- **FR-017**: La pantalla principal MUST mostrar un indicador con el número de avisos sin leer del usuario.
- **FR-018**: La app MUST consultar los avisos sin leer al abrirse, al volver a primer plano y de forma periódica mientras está abierta.
- **FR-019**: El centro de notificaciones MUST listar los avisos, los más recientes primero, con mensaje y fecha, y distinguir los no leídos con texto o ícono.
- **FR-020**: Tocar un aviso MUST abrir el detalle del traspaso relacionado, si lo hay, y marcarlo como leído.
- **FR-021**: El usuario MUST poder marcar todos los avisos como leídos.
- **FR-022**: Un mismo cambio de estado NO MUST mostrarse dos veces como aviso.
- **FR-023**: Un fallo al consultar los avisos NO MUST mostrar un número inventado en el indicador.
- **FR-024**: Para el rol de gerente, la app MUST ofrecer "Traspasos de mi sucursal" con los traspasos donde su sucursal es origen o destino, filtrables por estado, en modo de solo lectura; el empleado NO MUST ver ese acceso.
- **FR-030** *(aplazado el 2026-12-06: la entrega usa solo avisos dentro de la app)*: La app MUST mostrar los cambios de estado también como notificación del teléfono (push) cuando está cerrada o en segundo plano, además de los avisos dentro de la app.
- **FR-031**: La app MUST explicar el uso de las notificaciones del teléfono antes de pedir el permiso y MUST seguir funcionando con los avisos dentro de la app si el permiso se niega.
- **FR-032**: Tocar una notificación del teléfono MUST abrir el detalle del traspaso relacionado y marcar el aviso como leído.
- **FR-033**: La app MUST registrar el teléfono para recibir notificaciones al iniciar sesión y MUST dejar de recibirlas al cerrar sesión.
- **FR-034**: El mismo cambio de estado NO MUST aparecer duplicado entre la notificación del teléfono y el aviso dentro de la app.
- **FR-035**: Si las notificaciones del teléfono no están disponibles (servicio sin configurar o servidor sin soporte), la app MUST seguir mostrando todos los avisos dentro de ella sin errores visibles.
- **FR-029**: El gerente NO MUST poder aprobar, rechazar, marcar en camino ni marcar como recibido un traspaso desde la app; el detalle MUST indicarle que esas acciones se hacen en la web.
- **FR-025**: Los datos de traspasos y avisos MUST obtenerse mediante repositorios con implementación real y simulada, intercambiables sin tocar pantallas.
- **FR-026**: Los datos simulados MUST incluir traspasos en los 5 estados, de varios solicitantes y sucursales, y avisos leídos y no leídos.
- **FR-027**: Ante una respuesta de falta de permisos la app MUST mostrar un aviso sin cerrar la sesión; la sesión vencida se atiende como en el Sprint 2.
- **FR-028**: Todos los textos MUST estar en español y ningún error MUST mostrar detalles técnicos; la app NO debe mostrar precios.

### Entidades clave

- **Traspaso**: solicitud de piezas entre sucursales, con identificador, sucursal de origen y de destino, solicitante, aprobador (si lo hay), estado, fecha de solicitud y fecha de última actualización.
- **Detalle de traspaso**: prenda, código de barras, talla, color y cantidad de cada línea de la solicitud; una solicitud tiene una o más líneas de la misma prenda.
- **Estado de traspaso**: Solicitado, Aprobado, Rechazado, En camino o Recibido.
- **Notificación**: aviso al usuario con tipo, mensaje, fecha, si fue leída y el traspaso relacionado (puede faltar).
- **Resumen de avisos**: número de avisos sin leer, para el indicador.
- **Sesión del usuario**: nombre, rol y sucursal asignada, ya disponibles de los sprints anteriores.

## Criterios de éxito *(obligatorio)*

### Resultados medibles

- **SC-001**: Un empleado solicita un traspaso de una combinación de talla y color desde la ficha, con la prenda ya abierta, en menos de 40 segundos, y de tres combinaciones en menos de 90 segundos.
- **SC-002**: El 100 % de las solicitudes enviadas con un doble toque crea una sola solicitud.
- **SC-003**: El 100 % de las solicitudes rechazadas por existencia insuficiente muestra la existencia vigente y no crea nada.
- **SC-004**: Un empleado encuentra el estado de cualquiera de sus solicitudes en menos de 15 segundos desde la pantalla principal.
- **SC-005**: Un cambio de estado hecho en la web se ve en el indicador de avisos de la app en menos de 1 minuto con la app abierta, y al abrirla de nuevo.
- **SC-006**: Un mismo cambio de estado nunca genera dos avisos visibles.
- **SC-009** *(aplazado el 2026-12-06, ver FR-030)*: Con las piezas del push disponibles, la notificación del teléfono aparece en menos de 1 minuto tras el cambio de estado, con la app cerrada, y al tocarla se abre el detalle correcto.
- **SC-010**: Sin esas piezas, o con el permiso negado, el 100 % de los avisos sigue viéndose dentro de la app sin errores.
- **SC-007**: En las pruebas de aceptación con el teléfono físico se cumplen todos los escenarios de solicitud, lista, detalle y avisos.
- **SC-008**: Ninguna pantalla del sprint muestra precios ni mensajes técnicos al usuario.

## Supuestos

- Se construye sobre los Sprints 1 y 2: inicio de sesión, renovación de sesión, ficha, venta y escáner ya existen y no se reimplementan.
- Se usa el contrato real de `docs/openapi.yaml` de `develop`: solicitud, lista y detalle de traspasos, y lista, resumen y marcado de avisos. El cambio de estado lo hace la web.
- El servicio muestra al empleado las solicitudes que creó y al gerente las de su sucursal como origen o destino; "Mis solicitudes" del gerente se obtiene de las suyas dentro de ese resultado.
- El contrato **no entrega motivo de rechazo ni historial de cambios de estado**; por eso el detalle muestra el estado actual y las fechas de solicitud y de última actualización, y no un historial.
- Al registrarse una solicitud, el servicio avisa a los gerentes de la sucursal de origen; los avisos al empleado los genera el servicio con cada cambio de estado.
- El servicio recomienda consultar los avisos periódicamente (por ejemplo cada 30 segundos); esa consulta es la base de los avisos dentro de la app.
- **Las notificaciones push dependen de piezas que hoy no existen**: un proyecto de mensajería en la nube (servicio externo, que `docs/reglas.md` pide justificar y documentar), un endpoint del servidor para registrar el teléfono de cada usuario (`docs/openapi.yaml` no lo tiene) y que el servidor envíe el push al generar cada aviso. El servidor y la infraestructura pertenecen a otros integrantes y no se modifican desde este repositorio.
- La primera entrega del sprint garantiza los avisos dentro de la app; el push se activa cuando esas piezas existan, sin cambiar la experiencia dentro de la app (FR-035).
- No hay modo sin conexión ni caché de traspasos.
- Una solicitud desde la ficha lleva una sola prenda, con una o más combinaciones de talla y color pedidas a la misma sucursal de origen; el servicio acepta como máximo 50 líneas sin repetir la combinación.
- Los empleados usan celulares Android; iPhone queda previsto sin pruebas en este sprint.

## Fuera de alcance

- Aprobar, rechazar, enviar o recibir un traspaso desde la app, también para el gerente (son acciones de la web).
- Mesa de control de traspasos y reportes: son de la web.
- Notificaciones por correo o mensaje de texto.
- La preparación del servidor y del servicio de mensajería para el push (endpoint de registro del teléfono y envío): es de otros integrantes.
- Motivo de rechazo e historial de estados, mientras el servicio no los entregue.
- Precios y descuentos comerciales.
- Modo sin conexión y caché de traspasos.
