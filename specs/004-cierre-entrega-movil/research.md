# Investigación (Fase 0): Pulido, validación y entrega de la app móvil

## D1. Transporte para la entrega local

- **Decisión**: conectar la compilación Android de entrega a la API y a Keycloak por HTTP, con la IP de la computadora de la tienda en la red local. Sin HTTPS ni certificados.
- **Evidencia**: el manifiesto de depuración (`mobile/android/app/src/debug/AndroidManifest.xml`) ya incluye `usesCleartextTraffic`; el principal no. El realm de Keycloak usa `sslRequired: none`. La entrega es local por decisión del equipo (Docker Compose en la computadora de la tienda, sin dominio ni Cloudflare Tunnel).
- **Justificación**: la entrega local no dispone de dominio ni certificados. El riesgo (usuario, contraseña y token sin cifrar dentro de la red de la tienda) se acepta y se documenta; no aplica a un despliegue en internet.
- **Alternativas**: HTTPS con certificado propio (requiere dominio o autoridad certificadora local y confiar en el certificado en cada teléfono; fuera de la entrega local); release con una configuración de red que permita HTTP solo a direcciones privadas (más trabajo y toca el manifiesto principal; queda como mejora futura).
- **Dependencia**: Integrante 2 y Integrante 1 deben dejar la IP de la computadora estable, el firewall abierto para los puertos de la API y de Keycloak, y `ALLOWED_ISSUERS` con `http://<IP>:<puerto>/realms/checklizz`. El plan no modifica `infra/` ni `api/`.

## D2. Selección explícita de API real

- **Decisión**: el proceso de entrega compila con `USE_MOCK=false` y URLs explícitas (`http://<IP>`) para API y Keycloak. La validación de arranque rechaza URLs vacías o de marcador y acepta HTTP. Verificar que el artefacto no arranque con datos demo.
- **Evidencia**: `mobile/lib/core/config/app_config.dart` usa `USE_MOCK=true` si no se pasa el define; `service_locator.dart` cambia todas las implementaciones según esa opción.
- **Justificación**: evita entregar un APK que parezca operativo pero use datos locales.
- **Alternativas**: confiar en el valor predeterminado (rechazada porque inicia en modo demo); eliminar mock de toda la app (rechazada porque las pruebas siguen requiriendo repositorios simulados).

## D3. APK de depuración y versión

- **Decisión**: entregar un APK de depuración (`flutter build apk --debug`), sin llave de distribución. La versión visible se entrega en `APP_VERSION`, igual a `--build-name`; versión, build y hash se documentan en la evidencia.
- **Evidencia**: `mobile/android/app/build.gradle.kts` firma `release` con la llave de depuración y el manifiesto principal no permite HTTP; `mobile/pubspec.yaml` declara `1.0.0+1` y permite sobrescribir versión/build.
- **Justificación**: sin enlace de descarga ni actualizaciones remotas no hace falta una identidad de firma gestionada. Limitación conocida: el APK de depuración pesa más (cientos de MB) y en modo JIT puede ser menos fluido; la prueba de rendimiento (T022) se mide con esta misma compilación.
- **Alternativas**: release firmado con keystore y manifiesto que permita HTTP (más trabajo y custodia de llave; no necesario para la entrega local); commitear un keystore (prohibido).
- **Dependencia**: quien compila el APK debe acordar con el equipo cómo se copia el archivo a los teléfonos (cable USB o transferencia directa) y habilitar la instalación de orígenes desconocidos.

## D4. Stock bajo en la ficha

- **Decisión**: reutilizar `StockItem.levelFor` y `StockBadge`; mostrar “Agotado” cuando cantidad sea cero y “Stock bajo” cuando sea positiva e igual o inferior al umbral informado. En ambos casos se comunica mediante texto e ícono además del color.
- **Evidencia**: `mobile/lib/data/models/stock_item.dart`, `mobile/lib/shared/stock_badge.dart`, `mobile/lib/data/dto/prenda_dto.dart` y pruebas existentes de ficha.
- **Regla de límite**: la especificación define `cantidad <= umbral_alerta`. El DTO actual usa 2 como fallback si no llega umbral; confirmar que el contrato/servidor preserva ese comportamiento. No se duplican reglas de inventario ni se bloquean ventas/traspasos por la señal.
- **Alternativas**: duplicar clasificación en la vista (rechazada por divergencia); mostrar únicamente color (rechazada por accesibilidad).

## D5. Carga de imágenes y latencia

- **Decisión**: conservar `PrendaImage`, que reserva espacio y representa carga/error, y probar URLs relativas que la API resuelve contra el origen configurado.
- **Evidencia**: `mobile/lib/shared/prenda_image.dart` y `mobile/lib/data/dto/prenda_dto.dart`; contrato de fotos en `docs/openapi.yaml`.
- **Justificación**: ya existe el comportamiento requerido; solo hace falta regresión con la API local y una imagen no disponible.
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

- **Decisión**: mantener pruebas rápidas de ViewModels con dobles, pruebas de cliente contra respuestas simuladas, Flutter analyze/test y recorrido manual Android contra la API local. Registrar dispositivo, versión, rol, condiciones de red, resultado y evidencia sin credenciales/tokens.
- **Evidencia**: precedentes en `specs/003-traspasos-notificaciones/quickstart.md` y `docs/evidencia/sprint-3/bitacora-sprint-3.md`.
- **Justificación**: las pruebas unitarias no validan la conexión por la red local, Keycloak real ni la instalación del APK, por lo que se necesitan capas unitarias y aceptación manual.
- **Alternativas**: basarse solo en capturas o en ejecuciones anteriores (rechazado; no validan el artefacto final).
