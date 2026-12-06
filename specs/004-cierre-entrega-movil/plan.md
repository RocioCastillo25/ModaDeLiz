# Plan de implementación: Pulido, validación y entrega de la app móvil

**Rama propuesta**: `feature/mobile-cierre-entrega` | **Fecha**: 2026-12-06 | **Especificación**: [spec.md](spec.md)

**Entrada**: `specs/004-cierre-entrega-movil/spec.md`

## Resumen

Se prepara la app móvil para la entrega a la dueña: conexión obligatoria al sistema real por HTTPS privado, manejo coherente de fallas y sesión vencida, señal accesible de existencia baja, ayuda y versión dentro de la app, instalable Android firmado y distribuido por enlace privado, y evidencia de regresión y aceptación. Se conservan Flutter, MVVM, `ChangeNotifier`, repositorios reales/simulados y las dependencias existentes. No se modifica API, infraestructura ni web. iPhone se documenta como pendiente de validación.

La compilación de entrega debe forzar `USE_MOCK=false`, recibir URL HTTPS de API y Keycloak accesibles desde los teléfonos, y usar firma de distribución cuya llave no entre al repositorio. La señal de stock se basa en `cantidad <= umbral_alerta` entregado por el servicio, con valor predeterminado actual 2 cuando falta en el DTO; este comportamiento se verificará contra el contrato y los datos reales.

## Contexto técnico

**Lenguaje/Versión**: Dart 3, Flutter 3.47.2 (versión estable documentada por el Sprint 3).

**Dependencias principales**: dependencias existentes en `mobile/pubspec.yaml`: Flutter, `get_it`, `dio`, `flutter_secure_storage`, `connectivity_plus` y `mobile_scanner`. No se planean paquetes nuevos.

**Almacenamiento**: token y sesión en almacenamiento seguro existente. Sin caché nueva ni almacenamiento de credenciales de acceso al entorno. Llave de firma y secretos de compilación quedan fuera del repositorio.

**Pruebas**: `flutter analyze`, `flutter test`, pruebas de ViewModels con dobles/repositorios simulados, adaptadores HTTP falsos y recorrido Android con API real; matriz de aceptación por rol y por flujo.

**Plataforma objetivo**: Android como plataforma de entrega. iPhone conserva el código compartido, pero la compilación y validación de esta entrega se documentan como pendientes por falta de equipo Mac.

**Tipo de proyecto**: aplicación móvil.

**Metas de rendimiento**: en una red Wi-Fi estable y un dispositivo Android representativo identificado, al menos 19 de 20 operaciones de búsqueda y apertura de ficha deben mostrar contenido utilizable o un error recuperable en 5 segundos o menos. Registrar los tiempos, dispositivo y condiciones de red para reproducibilidad; la interfaz debe seguir interactiva mientras espera.

**Restricciones**: HTTPS con certificado confiable para API y Keycloak; `USE_MOCK=false` para entrega; no modificar `api/`, `infra/` ni `web/`; no secretos en Git; sin modo sin conexión ni precios; la API conserva la autoridad de permisos e inventario; APK privado firmado con llave externa al repositorio.

**Escala/alcance**: alrededor de 25 empleados, 5 gerentes y 5 sucursales; revisión de las pantallas existentes más ayuda, señal de existencia baja, configuración segura de entrega y documentación/evidencia final.

## Puerta de constitución

*Evaluación previa a investigación y diseño; se vuelve a comprobar al concluir Fase 1.*

| Principio | Evaluación | Estado |
|---|---|---|
| Arquitectura y límites | Solo cambios en `mobile/` y documentación del entregable; la app consume la API, no base de datos ni Keycloak para negocio. API, infraestructura y web quedan fuera de este cambio. | Cumple |
| MVVM y estructura | Se mantienen Views, ViewModels, Repository y Service existentes; la ayuda seguirá la estructura de features, sin acceso directo a HTTP desde la vista. | Cumple |
| Dependencias y DI | Se reutilizan paquetes y `get_it`; no se justifica agregar dependencias por ahora. | Cumple |
| Autenticación y sesión | Token sigue en almacenamiento seguro; 401 conduce a login/renovación existente, 403 no cierra sesión. El contexto recuperable no incluirá credenciales ni reenvío automático de mutaciones inciertas. | Cumple |
| Roles y reglas | Los permisos y el stock siguen validados por la API; la señal de bajo stock es solo informativa. | Cumple |
| Errores e interfaz | Sin modo offline, con reintentos seguros, textos en español, contraste y semántica distintos al color. | Cumple |
| Seguridad de transporte y entrega | El HTTP local de Compose no satisface el requisito de HTTPS del release. El plan requiere un endpoint HTTPS privado y certificado confiable, a proporcionar por infraestructura; no se permite relajar TLS desde la app. La llave de firma queda fuera de Git. | Cumple con dependencia externa |
| Pruebas | Se añaden pruebas a la lógica afectada y se valida en Android con servicio real antes de entregar. | Cumple |

**Bloqueo de entrega**: sin URL HTTPS privada para Keycloak y API, certificado confiable en los dispositivos y acceso al material de firma, no se puede declarar aceptado ni publicar el APK release real. El trabajo local puede avanzar con dobles de prueba, pero no debe sustituir la validación final.

## Investigación y decisiones

Ver [research.md](research.md). Las decisiones principales son: HTTPS privado sin excepción para release, compilación explícita sin mock, firma gestionada fuera del repositorio, avisos internos como canal mínimo y push condicionado a configuración Firebase disponible.

## Diseño y contratos

- Modelo de validación/entrega: [data-model.md](data-model.md).
- Configuración y condiciones de publicación: [contracts/entorno-entrega.md](contracts/entorno-entrega.md).
- Guía reproducible de validación: [quickstart.md](quickstart.md).
- El contrato funcional de endpoints sigue siendo [`docs/openapi.yaml`](../../docs/openapi.yaml); no se duplica ni modifica.

## Estructura del proyecto

### Documentación de esta funcionalidad

```text
specs/004-cierre-entrega-movil/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── entorno-entrega.md
├── checklists/
│   └── requirements.md
└── tasks.md                 # Se genera en /speckit-tasks
```

### Código fuente previsto

```text
mobile/
├── lib/
│   ├── core/config/app_config.dart             # selección explícita del entorno real
│   ├── features/ayuda/                          # ayuda, versión e instrucciones
│   ├── features/ficha_prenda/                   # señal de umbral en la ficha
│   ├── shared/                                  # aprovechar StockBadge y PrendaImage existentes
│   └── ...                                      # manejo de errores solo donde falte
├── android/app/build.gradle.kts                 # variante y firma release sin secretos
├── test/                                        # regresión unitaria y de recorrido
└── README.md                                    # actualizar guía de uso/entrega móvil
docs/evidencia/sprint-4-movil/                   # resultados y capturas sin secretos
```

**Decisión de estructura**: cambios acotados a la aplicación Flutter existente. La ayuda será una feature nueva con View y ViewModel `ChangeNotifier` registrados mediante `get_it`; la señal de stock reutilizará la clasificación y el badge actuales, no duplicará lógica. La versión visible se inyectará como `APP_VERSION`, con el mismo valor que `--build-name`, para no añadir dependencias. La configuración de compilación respetará el HTTPS y la firma release sin guardar llaves en el repositorio. La evidencia puede residir en `docs/`, pero nunca contendrá el enlace privado de descarga.

## Seguimiento de complejidad

| Cambio | Motivo | Alternativa más simple descartada |
|---|---|---|
| Exigir destino HTTPS privado | El release no debe enviar credenciales ni tokens sin cifrar y la política Android documentada requiere HTTPS. | Permitir HTTP en release: incumple el requisito de seguridad y la documentación existente. |
| Firma de distribución separada de debug | El APK se distribuirá por enlace privado y debe poder actualizarse con la misma identidad de firma. | Firmar con la llave debug: solo sirve para desarrollo y no es una custodia adecuada para entrega. |
| Gate de compilación sin mocks | `USE_MOCK` tiene valor predeterminado `true`; la entrega real debe hacer imposible confundir datos demo con los reales. | Confiar solo en que quien compila recuerde la bandera. |
