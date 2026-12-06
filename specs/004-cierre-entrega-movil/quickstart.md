# Guía rápida de validación: Sprint 4 móvil

Esta guía valida el release Android y los recorridos de aceptación. Requiere los endpoints privados HTTPS, certificados confiables, cuentas de prueba y llave de distribución provisionada fuera del repositorio. No pegues secretos ni tokens en comandos que queden guardados en el historial.

## 1. Validación local automatizada

Desde `mobile/`:

```text
flutter pub get
flutter analyze
flutter test
```

Resultado esperado: análisis sin errores y pruebas de regresión aprobadas.

## 2. Ejecutar contra servicios privados

```text
flutter run --dart-define=APP_VERSION=<version-aprobada> --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=https://<api-privada>/api/v1 --dart-define=KEYCLOAK_BASE_URL=https://<identidad-privada>
```

Resultado esperado: inicio de sesión real, consulta y ficha; no debe aparecer “Modo de prueba”. Verifica certificado y conectividad desde el mismo teléfono que se usará para la aceptación.

## 3. Recorridos de aceptación

1. Iniciar sesión como empleado y como gerente; confirmar sucursal/rol y permisos.
2. Buscar por texto y filtros; abrir ficha; revisar imagen, existencias y señal “Stock bajo”/“Agotado”. Probar cantidad arriba, igual y debajo del umbral.
3. Escanear un código conocido y uno desconocido; comprobar la alternativa manual si el permiso de cámara se niega.
4. Vender una pieza autorizada y confirmar que la ficha muestra la respuesta real. Con dos sesiones, intentar vender la última pieza y verificar que no queda stock negativo.
5. Crear/consultar traspaso, abrir avisos y comprobar la actualización de estado según los roles.
6. Repetir consultas y escrituras sin conexión, con servicio no disponible, timeout, 401, 403 y 409; confirmar mensajes claros y ausencia de envíos duplicados.
7. Probar texto ampliado, modo de reducción de movimiento, listas largas y carga de imagen lenta o fallida.
8. Cerrar sesión; verificar limpieza del contexto visible. Probar push si la configuración está disponible; de lo contrario verificar que los avisos internos funcionan sin errores.
9. En Wi-Fi estable, medir 20 búsquedas/aperturas en el Android identificado; al menos 19 deben mostrar contenido utilizable o error recuperable en 5 segundos o menos, con la interfaz interactiva.

Registrar dispositivo/modelo, versión, build, rol, red/entorno, resultado por paso y evidencia sin datos personales, contraseñas, tokens ni URLs con credenciales.

## 4. Compilar y distribuir

El equipo provisiona la configuración de firma localmente sin incluir keystore ni contraseñas en el repositorio. Luego compila con endpoints privados HTTPS y `USE_MOCK=false`:

```text
flutter build apk --release --build-name=<version-aprobada> --build-number=<build-aprobado> --dart-define=APP_VERSION=<version-aprobada> --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=https://<api-privada>/api/v1 --dart-define=KEYCLOAK_BASE_URL=https://<identidad-privada>
```

La app muestra la versión de `APP_VERSION`; debe coincidir con `--build-name`. Antes de distribuir, comprobar firma release (no debug), versión, instalación/arranque, certificado TLS y login real en teléfono. Publicar solo por el canal privado acordado con instrucciones de instalación. Registrar en evidencia el hash del APK y la aceptación/hallazgos de la dueña, nunca la URL privada.

## 5. Bloqueos

- Sin endpoint HTTPS privado y certificado confiable, detener la validación de release; no cambiar a HTTP como atajo.
- Sin llave release bajo custodia segura, no distribuir un APK que use la firma debug.
- Si no hay configuración push, registrar push como pendiente de plataforma y aceptar únicamente el canal interno, que debe permanecer funcional.
- La compilación/validación iPhone queda documentada como pendiente de equipo Mac.
