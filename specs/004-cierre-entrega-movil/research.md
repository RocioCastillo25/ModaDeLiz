# Investigación (Fase 0): Pulido, validación y entrega de la app móvil

## D1. Transporte seguro para la entrega

- **Decisión**: conectar la compilación Android de entrega a API y Keycloak mediante endpoints HTTPS privados con certificados confiables para los dispositivos de prueba.
- **Evidencia**: `mobile/README.md` y `specs/001-base-app-movil-login/contracts/auth-api.md` distinguen debug HTTP de release HTTPS; `docs/project-context.md` exige comunicación cifrada. Compose expone HTTP, por lo que no constituye por sí solo un entorno válido para el release.
- **Justificación**: credenciales y tokens no deben viajar en claro. El usuario eligió mantener HTTPS para la entrega.
- **Alternativas**: permitir HTTP en release (rechazada por seguridad y por la política documentada); usar únicamente un build debug (no cumple la entrega Android release); hacer pública la infraestructura con túnel/dominio (no es requisito acordado; puede existir HTTPS privado sin publicar acceso).
- **Dependencia**: Integrante 2 debe proporcionar URL privada y certificado confiable accesibles desde los teléfonos; Integrante 1 debe permitir el emisor Keycloak correspondiente. El plan no modifica `infra/` ni `api/`.

## D2. Selección explícita de API real

- **Decisión**: el proceso de entrega compila con `USE_MOCK=false` y URLs HTTPS explícitas para API y Keycloak. Verificar que el artefacto no arranque con datos demo.
- **Evidencia**: `mobile/lib/core/config/app_config.dart` usa `USE_MOCK=true` si no se pasa el define; `service_locator.dart` cambia todas las implementaciones según esa opción.
- **Justificación**: evita entregar un APK que parezca operativo pero use datos locales.
- **Alternativas**: confiar en el valor predeterminado (rechazada porque inicia en modo demo); eliminar mock de toda la app (rechazada porque las pruebas siguen requiriendo repositorios simulados).

## D3. Firma y versión del APK

- **Decisión**: generar Android release con una llave de distribución controlada por el equipo, no incluida en Git; la firma se configura mediante material local protegido. La versión visible se entrega en `APP_VERSION`, igual a `--build-name`; versión y build se documentan con el hash en evidencia, y el enlace se comparte por un canal privado separado.
- **Evidencia**: `mobile/android/app/build.gradle.kts` usa actualmente firma debug en `release`; `mobile/.gitignore` excluye llaves; `mobile/pubspec.yaml` declara `1.0.0+1` y permite sobrescribir versión/build.
- **Justificación**: la llave debug no es una identidad de distribución gestionada y dificulta actualizaciones confiables. No se guardará material de firma en el repo ni en la documentación.
- **Alternativas**: firmar con debug (rechazada para el release de entrega); commitear el keystore (prohibido); añadir una dependencia de metadatos solo para leer la versión (innecesaria mientras el build define `APP_VERSION` y usa el mismo `--build-name`); entregar sin firma verificable (no satisface la instalación/actualización controlada).
- **Dependencia**: equipo debe acordar custodio, respaldo y transferencia segura de la llave; el flujo de validación debe funcionar sin que la llave aparezca en CI/logs o Git.

## D4. Stock bajo en la ficha

- **Decisión**: reutilizar `StockItem.levelFor` y `StockBadge`; mostrar “Agotado” cuando cantidad sea cero y “Stock bajo” cuando sea positiva e igual o inferior al umbral informado. En ambos casos se comunica mediante texto e ícono además del color.
- **Evidencia**: `mobile/lib/data/models/stock_item.dart`, `mobile/lib/shared/stock_badge.dart`, `mobile/lib/data/dto/prenda_dto.dart` y pruebas existentes de ficha.
- **Regla de límite**: la especificación define `cantidad <= umbral_alerta`. El DTO actual usa 2 como fallback si no llega umbral; confirmar que el contrato/servidor preserva ese comportamiento. No se duplican reglas de inventario ni se bloquean ventas/traspasos por la señal.
- **Alternativas**: duplicar clasificación en la vista (rechazada por divergencia); mostrar únicamente color (rechazada por accesibilidad).

## D5. Carga de imágenes y latencia

- **Decisión**: conservar `PrendaImage`, que reserva espacio y representa carga/error, y probar URLs relativas que la API resuelve contra el origen configurado.
- **Evidencia**: `mobile/lib/shared/prenda_image.dart` y `mobile/lib/data/dto/prenda_dto.dart`; contrato de fotos en `docs/openapi.yaml`.
- **Justificación**: ya existe el comportamiento requerido; solo hace falta regresión con el endpoint HTTPS privado y una imagen no disponible.
- **Alternativas**: introducir un cargador de imágenes o caché nueva (no justificado por la entrega y fuera de los límites actuales).

## D6. Avisos internos y push

- **Decisión**: avisos dentro de la app y registro/destino ya disponible son el mínimo de aceptación; validar push real solo si existe configuración Firebase local y el servidor/credenciales de mensajería están listos. `NoopPushService` sin configuración no debe impedir la entrega base.
- **Evidencia**: `mobile/lib/data/services/push_service.dart` define `NoopPushService`, y `service_locator.dart` lo registra; `pubspec.yaml` no contiene Firebase. El servidor de registro fue integrado en PR #67, pero eso no prueba que haya proyecto Firebase ni envío push operativo.
- **Justificación**: separa el requisito garantizado (avisos internos) de una dependencia externa que aún puede faltar.
- **Alternativas**: declarar push completo solo porque existe endpoint (rechazada: falta SDK/configuración y envío real); bloquear toda entrega por push (rechazada por el requisito de fallback interno).

## D7. Errores y sesión

- **Decisión**: reutilizar excepciones tipadas e interceptor; mantener mensajes para 401, 403 y 409; preservar únicamente contexto no sensible y no reintentar automáticamente ventas o solicitudes cuando la respuesta sea incierta.
- **Evidencia**: `mobile/lib/core/network/api_exception.dart`, `auth_interceptor.dart`, ViewModels de venta y traspasos, y reglas de `docs/reglas.md`.
- **Justificación**: un reenvío tras timeout puede causar doble operación; la interfaz debe permitir consulta/reintento deliberado.
- **Alternativas**: repetir mutaciones de forma automática (rechazada por riesgo de duplicación); tratar 403 como sesión vencida (rechazada por contrato).

## D8. Estrategia de pruebas y evidencia

- **Decisión**: mantener pruebas rápidas de ViewModels con dobles, pruebas de cliente contra respuestas simuladas, Flutter analyze/test y recorrido manual Android contra el endpoint HTTPS. Registrar dispositivo, versión, rol, condiciones de red, resultado y evidencia sin credenciales/tokens.
- **Evidencia**: precedentes en `specs/003-traspasos-notificaciones/quickstart.md` y `docs/evidencia/sprint-3/bitacora-sprint-3.md`.
- **Justificación**: unit tests no validan confianza TLS, firma, Keycloak real ni instalación del APK, por lo que se necesitan capas unitarias y aceptación manual.
- **Alternativas**: basarse solo en capturas o en ejecuciones anteriores (rechazado; no validan el artefacto final).
