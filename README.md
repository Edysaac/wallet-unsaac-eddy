# Wallet UNSAAC — Sesión 2

Aplicación de finanzas personales de **Desarrollo de Software II (IF616BIN)**,
UNSAAC. Incluye el taller de BLoC y los cuatro retos de la guía 2, integrados
localmente en la rama `sesion-02`.

Los movimientos se almacenan **en memoria** y se restablecen al reiniciar el
proceso. Firebase se inicializa en Android; esta sesión no utiliza autenticación
ni Firestore. Se conservan el tema, la privacidad y la paleta de la sesión 1.

## Ejecutar

Requisitos: Flutter estable con Dart compatible con `^3.12.2`, Android Studio,
SDK Android, emulador o dispositivo con depuración USB y Git.

Desde una copia que contenga la rama de la sesión 2, configura Firebase como se
indica abajo y ejecuta:

```powershell
git switch sesion-02
flutter pub get
flutter devices
flutter run
```

Si aparecen varios dispositivos, usa `flutter run -d <id>` con el identificador
mostrado por `flutter devices`.

## Firebase para Android

Configuración utilizada: proyecto `wallet-unsaac-a72ed`, paquete
`pe.edu.unsaac.wallet_unsaac`. En una copia nueva, restaura la configuración de
ese proyecto si tienes acceso, o utiliza uno propio:

1. Crea o selecciona el proyecto en Firebase Console.
2. Instala Firebase CLI e inicia sesión con `firebase login`.
3. Configura la aplicación desde la raíz del repositorio:

```powershell
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android
```

Selecciona el proyecto y permite regenerar
[`lib/firebase_options.dart`](lib/firebase_options.dart). Comprueba que exista
`android/app/google-services.json` y que corresponda al paquete Android. La
tarjeta **Firebase: conectado** confirma la inicialización de Firebase Core.

No se versionan `google-services.json`, `key.properties`, `*.jks`, `*.keystore`
ni `serviceAccountKey.json`. No agregues credenciales administrativas.

## Alcance de la guía 2

| Parte | Funcionalidad |
|---|---|
| Taller | Cargar, agregar, eliminar y vaciar movimientos mediante `MovementsBloc`. |
| Reto 1 | Editar título y monto conservando id, cantidad y posición. |
| Reto 2 | Mostrar el guardado sin ocultar la lista; bloquear altas mientras espera. |
| Reto 3 | SnackBar de error, último resumen conservado y reintento de carga. |
| Reto 4 | Filtros Todos/Ingresos/Egresos sin alterar los totales globales. |

La semilla contiene 7 registros: ingresos S/ 1,770.00, egresos S/ 495.40 y saldo
S/ 1,274.60. Las nuevas altas se añaden al final. Vaciar historial solicita
confirmación; actualizar vuelve a leer los datos actuales sin restaurar la semilla.

## Arquitectura y decisiones

`presentation → domain ← data`. El dominio define entidades y el contrato
`WalletRepository`; datos implementa el repositorio en memoria; presentación
coordina eventos, estados e interfaz. El detalle está en
[`docs/arquitectura.md`](docs/arquitectura.md).

```text
lib/features/wallet/
├── domain/        # entidades y contrato del repositorio
├── data/          # implementación del repositorio en memoria
└── presentation/  # blocs/movements, cubit, pages y widgets
test/              # pruebas unitarias y de widgets (en la raíz)
```

- `RepositoryProvider` inyecta el repositorio por encima de `BlocProvider`.
  Los providers están por encima de `MaterialApp` para conservar los movimientos
  al cambiar el tema.
- Los estados son sellados e inmutables y utilizan `Equatable`. Los totales se
  calculan en `WalletSummary`; el repositorio devuelve listas no modificables.
- Eventos: `MovementsStarted`, `MovementAdded`, `MovementUpdated`,
  `MovementRemoved`, `MovementsCleared` y `MovementsFilterChanged`.
- Estados: `Initial`, `Loading`, `Ready` y `Failure`. Solo el inicio o la recarga
  emiten `Loading`; las modificaciones mantienen el contenido durante la espera.
- `Ready` conserva `isSaving` y el filtro. `Failure` puede conservar el último
  resumen válido. Reintentar recarga; no repite automáticamente un alta fallida.
  Se eligió `Failure` para mantener un único contrato de errores y permitir que
  el listener muestre el aviso sin perder el contexto anterior.
- `BlocSelector` actualiza el listado filtrado; cambiar solo el filtro no
  reconstruye la tarjeta del saldo.

## Verificación

```powershell
flutter analyze
flutter test
flutter build apk --debug
```

Resultado registrado el **29/11/2026** con Flutter **3.47.5** y Dart **3.13.4**:
análisis sin observaciones, **80 pruebas aprobadas** y APK de depuración compilado.
Las pruebas cubren entidades, repositorio, estados, Bloc e interfaz.

| Grupo | Pruebas | Comportamiento cubierto |
|---|---:|---|
| Base de sesión 1 y taller | 40 | Incluye estado inicial, alta, baja, limpieza, errores e igualdad. |
| Reto 1 | 11 | Edición, identidad, posición, saldo, validación y cancelación. |
| Reto 2 | 7 | Secuencia de guardado, inmutabilidad y contenido visible. |
| Reto 3 | 8 | Errores, SnackBar único, contexto y reintento sin red. |
| Reto 4 | 14 | Tres filtros, saldo global, conservación del filtro y reconstrucciones. |
| **Total** | **80** | Todos los grupos forman parte de la misma suite. |

Para observar el guardado o reproducir errores controlados, detén la ejecución
actual y usa una de estas variantes:

```powershell
flutter run --dart-define=LATENCIA_MS=3000
flutter run --dart-define=SIMULAR_ERROR=true
flutter run --dart-define=SIMULAR_ERROR_ALTA=true
```

La segunda variante falla una vez en la carga inicial; la tercera, en la primera
alta. `flutter run` sin opciones inicia el comportamiento normal.

## Problemas frecuentes

- Sin dispositivo: inicia el emulador y comprueba `flutter devices`.
- Falta `google-services.json`: completa la configuración Firebase anterior.
- `flutterfire` no reconocido en Windows: agrega `%LOCALAPPDATA%\Pub\Cache\bin`
  al PATH de tu terminal.
- Fecha distinta a la esperada: verifica fecha y zona horaria del emulador
  (Lima, GMT-5); los movimientos usan la fecha local del dispositivo.

## Informe y referencias

El [informe editable D1](docs/Informe_D1_Sesion02_UNSAAC.docx) contiene el taller,
los retos, sus criterios de aceptación y espacios para capturas, incluida la
evidencia de las ramas `sesion-02` y `reto-1` a `reto-4`.

Material principal: guía de aplicación de la sesión 2, del curso IF616BIN.
Referencias técnicas: [Flutter](https://docs.flutter.dev/),
[BLoC](https://bloclibrary.dev/),
[Firebase para Flutter](https://firebase.google.com/docs/flutter/setup).
Se utilizó Codex para apoyar código, pruebas y documentación; el informe incluye
la declaración de uso de IA y un campo para la revisión personal del estudiante.
