# Manual técnico — Wallet UNSAAC, cierre local S10

## Entorno y alcance

Entorno ejecutado: Windows, Flutter 3.47.5, Dart 3.13.4, JDK de Android Studio,
Gradle wrapper 9.1.0, Android SDK/build-tools 36.0.0, bundletool 1.18.3.
Emulador: Medium Phone, Android 17/API 37, x86_64. Paquete del taller:
`pe.edu.unsaac.wallet_unsaac`, `10.0.0+10`, minSdk 24 y targetSdk 36.
Las versiones distintas del material del docente no se sustituyen ficticiamente.

La publicación en Play y el reto 1 están excluidos por indicación del estudiante.
El [reto de CI](integracion_continua.md) tiene workflow y auxiliares implementados,
con ejecución alojada pendiente. No cambia los comandos manuales del taller.
El [reto de flavors](entornos.md) separa desarrollo local de producción Firebase;
las nuevas salidas y comandos reemplazan las rutas sin flavor del taller.

## Arquitectura

La aplicación está organizada por funcionalidades y capas. La interfaz utiliza
Blocs/Cubits, el dominio define entidades/contratos y la capa de datos adapta
Firebase o HTTP. [WalletApp](../lib/app.dart) compone dependencias y router;
[main](../lib/main.dart) inicializa Flutter, Firebase y preferencias antes de runApp.

```mermaid
flowchart LR
  UI[Flutter: páginas y formularios] --> Estado[Blocs / Cubits]
  Estado --> Contratos[Dominio: entidades y repositorios]
  Datos[Adaptadores Firebase / HTTP] --> Contratos
  Datos --> Servicios[Firebase Auth / Firestore / Open-Meteo]
  Auth[AuthBloc] --> Router[GoRouter: guardas y shell]
```

- Autenticación: adaptador Firebase, stream de sesión, AuthBloc y redirecciones.
- Movimientos: instancia Firestore asociada al UID de la sesión; streams de datos,
  validaciones, auditoría y borrado lógico por `deletedAt`.
- Navegación: splash/acceso/registro públicos; billetera/panel/perfil/ajustes
  protegidos. El detalle usa `/movement/:id`; Android admite `wallet://unsaac/...`.
- Clima/aire: HTTP con timeout, clasificación de fallos y reintentos transitorios.
- Panel: cálculo determinista y caché en memoria; tarjetas con RepaintBoundary.
- Preferencias: tema persistido localmente y privacidad visual de importes.

## Configuración local

```powershell
flutter doctor -v
flutter pub get
flutter analyze
flutter test
flutter run -d emulator-5554
```

Configurar Firebase para el applicationId correcto. El archivo Android de
servicios y las credenciales de firma son locales. Las opciones cliente Firebase
no sustituyen la autorización por reglas. Nunca copiar un PAT, clave privada o
cuenta de servicio al código cliente. Los flags `AUTH_LOCAL` y de errores simulados
solo se usan en demostraciones controladas, no para afirmar acceso al backend.

Las URLs meteorológicas y la clave opcional se inyectan por configuración de
compilación según [ApiConfig](../lib/core/config/api_config.dart). Los valores
compilados no son un almacén de secretos: no distribuir el PAT local usado en S7.

## Firestore y seguridad

Ruta de datos: `users/{uid}/transactions/{txId}`. Las [reglas](../firestore.rules)
verifican propietario, campos admitidos, tipos, límites y auditoría. El router
protege navegación; no reemplaza la autorización del servidor. Las reglas locales
no demuestran por sí mismas qué reglas están publicadas.

`createdAt`, `updatedAt` y `createdBy` registran auditoría. El borrado lógico deja
el documento recuperable y no equivale al borrado de cuenta/datos personales.
No hay aún flujo de eliminación de cuenta ni recurso web: brecha para una futura
publicación pública, no una funcionalidad que deba anunciarse como existente.

Release conserva TLS estándar. La configuración de confianza de la estación está
limitada a debug; no hay callback que acepte certificados arbitrarios en release.
El rechazo de certificados en el emulador se diagnostica como entorno, sin
ocultarlo bajo la afirmación de que el flujo de login pasó allí.

## Pruebas y mediciones

- S10 comenzó con analyze limpio y 324 pruebas Flutter aprobadas.
- Reto 3 S10: 10 casos nuevos de entorno/inyección; total 334, analyze limpio.
- S9 ejecutó adicionalmente 1 integración Android con repositorios en memoria;
  no se cuenta como prueba del Firebase real ni se afirma repetida en S10.
- S9 registró 20/20 casos de reglas en emulador local; no es un deploy.
- Cobertura S9: 2451/2798 líneas, 87,60 %, sin confundir archivos ausentes con cubiertos.
- [Rendimiento](informe_rendimiento.md): observaciones de frames, no garantía de FPS.
- [Escaneo de secretos](escaneo_secretos.md): avisos clasificados de configuración
  cliente Firebase; no equivale a garantía absoluta de ausencia de secretos.

```powershell
flutter test --coverage
python tool/coverage_summary.py
flutter test integration_test/app_test.dart -d emulator-5554
npm ci --prefix test/firestore_rules
powershell -NoProfile -File tool/test_firestore_rules.ps1
```

La integración instala una app de prueba y requiere dispositivo; no ejecutarla
sobre la instalación release del usuario sin considerar el conflicto de firmas.
No es necesario repetir todos estos comandos para una modificación documental.

## Firma, build y recuperación

Seguir [publicación](publicacion.md) para generar PKCS12, completar la plantilla,
compilar, validar y verificar. Contrastar siempre el certificado del APK con el
release esperado. El modo debug del fallback nunca acredita firma de publicación.

Proteger y respaldar fuera del equipo: almacén activo, contraseña/alias y símbolos
de cada build. Los símbolos se relacionan con una compilación concreta. Borrar
`build/` sin respaldo puede impedir interpretar fallos ofuscados. Los paquetes,
símbolos y almacenes no se agregan al repositorio de código.

Para reinstalar con distinta firma, Android exige desinstalación; afecta datos
locales. No elimina automáticamente Firebase Auth ni documentos de Firestore.
Para distribuir por Play, diferenciar clave de subida y firma administrada por
Play App Signing; esa configuración no se realizó en este taller.

## Preguntas de sustentación y respuestas de referencia

1. **¿Por qué capas?** Aíslan UI, decisiones de dominio y servicios externos para
   sustituir repositorios y probar fallos sin red real.
2. **¿Qué protege los datos?** Auth identifica al usuario; las reglas autorizan
   cada operación por UID. Ocultar rutas o importes no sustituye esas reglas.
3. **¿Por qué Bloc?** Centraliza eventos y transiciones asíncronas verificables;
   setState sigue siendo válido para estado local de formularios.
4. **¿Qué prueba demuestra un fallo de red?** Mostrar el caso concreto de clima o
   GitHub en la suite y explicar que un mock no valida la disponibilidad externa.
5. **¿Cómo se firmó?** Almacén PKCS12 local, lectura mediante Properties en Gradle
   y certificado release comprobado en AAB y APK.
6. **¿APK o AAB?** APK instalable; AAB se transforma en APK mediante bundletool o Play.
7. **¿Qué datos se declaran?** Cuenta, movimientos y datos técnicos/proveedores
   según el comportamiento real; Cusco fijo no es GPS del usuario.
8. **¿Qué falta?** Adaptación GitHub, eliminación de cuenta, contacto/política final,
   identidad gráfica y evidencias externas; Play excluido del alcance actual.

Estas respuestas orientan la preparación; no acreditan que la defensa se haya
realizado. Cada integrante debe demostrar y justificar el código con sus palabras.
