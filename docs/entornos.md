# Reto 3 S10 — flavors dev/prod y aislamiento de datos

Rama: `sesion-10-reto-3`, desde el cierre local del reto 2 (`0f62fca`).
Android tiene flavors reales, no solo un cambio de texto en la interfaz.

## Decisión de entornos

| Aspecto | dev | prod |
| --- | --- | --- |
| applicationId | `pe.edu.unsaac.wallet_unsaac.dev` | `pe.edu.unsaac.wallet_unsaac` |
| Nombre launcher | Wallet UNSAAC DEV | Wallet UNSAAC |
| Versión | 10.0.0-dev, código 10 | 10.0.0, código 10 |
| Cuentas | Repositorio en memoria | Firebase Auth actual |
| Movimientos | Repositorio en memoria | Firestore por UID actual |
| Arranque Firebase | Desactivado en Dart y provider nativo retirado | Configuración actual de producción |
| Preferencias Android | Sandbox del paquete .dev | Sandbox del paquete original |
| Señal visual | Banner DEV y explicación de datos locales | Interfaz normal |
| URLs REST | Inyectadas; proveedores públicos de clima/aire por defecto | Inyectadas; mismos proveedores de solo lectura por defecto |

No se creó un segundo proyecto Firebase ni se asegura haber probado dos backends
cloud. DEV es deliberadamente local: sus cuentas y movimientos desaparecen al
reiniciar su proceso y no representan los datos de una cuenta real. Las consultas
meteorológicas pueden usar Internet; «datos locales» se refiere a cuenta/billetera,
no a que todo el APK funcione sin ninguna red.

El identificador prod no cambia: el APK puede actualizar la release anterior si
mantiene su firma. DEV tiene otro identificador y puede instalarse al lado, sin
desinstalar ni copiar cuentas o preferencias de prod.

## Implementación

- [Gradle](../android/app/build.gradle.kts): dimensión `environment`, flavors dev y
  prod, sufijo .dev y etiquetas diferentes. Las tareas Google Services de dev se
  omiten para no procesar el JSON de producción contra otro identificador.
- [Manifest DEV](../android/app/src/dev/AndroidManifest.xml): elimina
  FirebaseInitProvider, que en Android puede ejecutarse antes de Dart.
- [EnvironmentConfig](../lib/core/config/app_environment.dart): el flavor nativo
  selecciona el entorno; si APP_ENV se declara, debe coincidir. Un nombre
  desconocido o una combinación cruzada falla antes del arranque de Firebase.
- [FirebaseBootstrap](../lib/core/config/firebase_bootstrap.dart): dev retorna un
  estado local explicativo sin llamar a Firebase.initializeApp.
- [WalletApp](../lib/app.dart): dev selecciona los repositorios locales incluso
  si recibe por error un estado Firebase.ready; su builder no crea Firestore.
- [pubspec](../pubspec.yaml): prod es el flavor predeterminado. Los tests host
  mantienen su comportamiento histórico si no reciben un flavor.

No se modificaron las reglas de producción, no se desplegaron servicios y no se
copiaron documentos entre entornos. Para una futura nube de staging habría que
crear un proyecto Firebase separado y su configuración; cambiar solo el package
o el nombre de una app no aísla datos que apunten al mismo backend.

## Inyección de URL y clave

Los ejemplos versionables no contienen secretos:
[dev](../config/dev.example.json) y [prod](../config/prod.example.json).
APP_ENV controla la comprobación de coherencia; las URLs y la clave opcional
meteorológica son leídas con String.fromEnvironment desde
[ApiConfig](../lib/core/config/api_config.dart).

```powershell
flutter run --flavor dev --dart-define-from-file=config/dev.example.json
flutter run --flavor prod --dart-define-from-file=config/prod.example.json
```

También se pueden añadir valores individuales mediante `--dart-define`.
No colocar una clave privada o PAT en esos argumentos: los valores compilados
son extraíbles del cliente. La API pública de Open-Meteo usada aquí no necesita
una clave; se deja vacía. El mecanismo opcional se prueba con un valor ficticio y
MockClient, nunca con un secreto real ni enviándolo a un proveedor de prueba.
GitHub autenticado permanece sin token en ambos ejemplos distribuibles.

Para ajustes propios, copiar un ejemplo a `config/dev.local.json` o
`config/prod.local.json`, ignorados por Git. No reutilizar el archivo local del
PAT S7 para construir estos APK. La misma URL meteorológica pública en ambos
ejemplos no mezcla cuentas ni movimientos: esos flujos van por repositorios
distintos, y las coordenadas consultadas son fijas de Cusco.

## Builds y salidas actuales

```powershell
flutter build apk --flavor dev --dart-define-from-file=config/dev.example.json --release --obfuscate --split-debug-info=build/symbols/dev
flutter build apk --flavor prod --dart-define-from-file=config/prod.example.json --release --obfuscate --split-debug-info=build/symbols/prod
flutter build appbundle --flavor prod --dart-define-from-file=config/prod.example.json --release --obfuscate --split-debug-info=build/symbols/prod
```

| Archivo | Uso |
| --- | --- |
| `build/app/outputs/flutter-apk/app-dev-release.apk` | Instalación local de desarrollo |
| `build/app/outputs/flutter-apk/app-prod-release.apk` | Instalación local con Firebase real |
| `build/app/outputs/bundle/prodRelease/app-prod-release.aab` | Paquete prod para futura distribución |
| `build/symbols/dev/` y `build/symbols/prod/` | Símbolos separados de cada compilación |

Las salidas sin flavors del taller son históricas; no confundirlas con los
paquetes nuevos. Respaldar los símbolos fuera de build y fuera del equipo antes de
limpiar. Conservar su asociación con el AAB/APK concreto y no subirlos en claro.

## Pruebas de configuración e inyección

```powershell
flutter test test/app_environment_test.dart test/environment_api_injection_test.dart
flutter test test/environment_api_injection_test.dart --dart-define=OPEN_METEO_BASE_URL=https://weather.dev.example --dart-define=AIR_QUALITY_BASE_URL=https://air.dev.example --dart-define=OPEN_METEO_API_KEY=example-test-only
flutter analyze
flutter test
```

Se añaden 10 casos al proyecto: selección/coherencia de entorno, bloqueo de
configuración cruzada, bootstrap dev sin apps Firebase, selección local aunque
el estado recibido diga ready y dos peticiones HTTP simuladas. Las dos pruebas
de HTTP se vuelven a ejecutar con URL/clave ficticias inyectadas; no son dos casos
nuevos y no consultan la red. El fixture de aire incluye unidades/UTF-8 coherentes
con el contrato real, sin relajar la validación del mapper de producción.

## Verificación de instalación y aislamiento

1. Inspeccionar ambos APK con aapt: ids, versión y nombres diferentes.
2. Verificar con apksigner que mantienen la firma release.
3. Comprobar en el manifiesto empaquetado que dev no contiene FirebaseInitProvider
   y prod sí. No basta revisar únicamente el XML fuente.
4. Instalar ambos paquetes, usando `adb install -r` para actualizar prod con la
   misma firma. No se desinstala ni se borra la cuenta de producción.
5. Abrir DEV. Para la demostración local, ingresar con
   `estudiante@unsaac.edu.pe` / `wallet123`: son credenciales ficticias incluidas
   en el repositorio local, no una cuenta Firebase.
6. Crear un movimiento de prueba en DEV y observar el aviso de datos en memoria.
   La ausencia de Firebase en el arranque y la selección de repositorios locales
   impiden que esa operación consulte/escriba la colección prod.
7. Abrir prod y verificar su identidad separada. El login en el emulador puede
   seguir afectado por la inspección HTTPS de Avast: no declarar ese flujo exitoso
   si vuelve a fallar. Para una comprobación funcional remota usar el celular,
   como se hizo durante el taller.

El aislamiento de cuentas/billetera se comprueba mediante ids nativos diferentes,
provider dev ausente y pruebas de composición/arranque. No se presenta como una
prueba de dos Firebase cloud ni se ejecutan operaciones sobre datos reales para
fabricar una demostración de aislamiento.

## Compatibilidad con CI

En esta rama, el [workflow](../.github/workflows/flutter-ci.yml) construye
explícitamente prod con su ejemplo de configuración y símbolos en el subdirectorio
prod. El [auxiliar](../tool/ci_android_release.py) verifica la nueva ruta del AAB.
El artefacto descifrado conserva el nombre lógico `app-release.aab` para mantener
estable el procedimiento de recuperación. La rama independiente del reto 2
conserva sus comandos originales sin flavors.

El build alojado en GitHub continúa pendiente de publicar/configurar secretos;
compilar localmente estas variantes no acredita una ejecución remota del CI.

## Resultados ejecutados el 27/12/2026

| Comprobación | Resultado |
| --- | --- |
| Casos nuevos de entorno/HTTP | 10 aprobados |
| Repetición con URLs/clave ficticias inyectadas | 2 aprobados, contados como repetición |
| Suite Flutter completa | 334 aprobadas; analyze sin observaciones |
| APK dev | 55 356 799 bytes, id .dev, versión 10.0.0-dev, no debuggable |
| APK prod | 55 359 667 bytes, id original, versión 10.0.0, no debuggable |
| Certificados APK | Ambos coinciden con la firma release del taller |
| Provider Firebase empaquetado | Ausente en dev; presente en prod |
| AAB prod | 54 906 011 bytes; bundletool y verificador CI aprobaron |
| Símbolos | 3 por flavor y copia local ignorada fuera de build |
| Instalación | Ambos paquetes presentes; prod actualizado sin desinstalar |
| DEV en ejecución | Login ficticio y alta local «Prueba DEV aislada», ingreso 25 |
| Saldo DEV tras el alta | 1299,60, desde la base de demostración de 1274,60 |
| PROD en ejecución | Abrió su pantalla de acceso; no se autenticó una cuenta real en esta comprobación |

Android reportó directorios diferentes:
`/data/user/0/pe.edu.unsaac.wallet_unsaac.dev` y
`/data/user/0/pe.edu.unsaac.wallet_unsaac`. Cambiar de una tarea a otra mantuvo
la sesión de demostración solo en DEV. La ausencia del movimiento en una pantalla
de login no se considera una prueba de contenido del servidor: no se consultó
ni se modificó Firestore real durante esta demostración.

Se resolvió un conflicto de GeneratedPluginRegistrant al ejecutar pruebas/build
en paralelo: las compilaciones se repitieron secuencialmente, sin editar el
registrante generado ni eliminar integration_test del proyecto. No ejecutar
comandos Flutter que regeneran plugins simultáneamente en el mismo checkout.
La confianza Java local para descargar dependencias quedó restringida al proceso,
igual que en el taller; no se trasladó al APK release.

El estudiante confirmó las capturas del reto 3 al cerrar esta etapa. Los archivos
no se recibieron como adjuntos: su revisión e incorporación al informe siguen
pendientes, al igual que el resultado individual de la comprobación funcional
de la nueva prod en celular.
No hay nuevas capturas de Play ni ejecución alojada del CI.

## Referencias

- [Flavors Android en Flutter](https://docs.flutter.dev/deployment/flavors).
- [Configuración Firebase por entorno y arranque nativo](https://firebase.google.com/docs/projects/multiprojects).
- [Documentación del reto 2](integracion_continua.md).
