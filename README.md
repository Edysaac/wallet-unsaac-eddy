# Wallet UNSAAC — Sesión 2: taller guiado y cuatro retos (D1)

Aplicativo de finanzas personales del curso **Desarrollo de Software II
(IF616BIN)** de la Escuela Profesional de Ingeniería Informática y de Sistemas
de la UNSAAC.

Esta versión implementa el **taller guiado de la Sesión 2**, sobre los cuatro
retos terminados de la Sesión 1. Incorpora `MovementsBloc` con eventos explícitos
de carga, alta, baja y limpieza; estados sellados; repositorio inyectado;
igualdad por valor y pruebas unitarias. Conserva Material 3, tema persistente,
privacidad, paleta y la configuración de Firebase para Android.

Los datos viven en memoria: sobreviven a cambios de tema y recargas del resumen,
pero se restablecen al reiniciar el proceso. Autenticación y Firestore se
incorporan en las sesiones 3 y 5. El **reto 1 de la Sesión 2** incorpora edición
de movimientos, el **reto 2** añade guardado visible y el **reto 3** conserva el
contexto ante fallos con un SnackBar y reintento. El **reto 4** permite filtrar
Todos, Ingresos o Egresos sin alterar el saldo total. El taller y los cuatro retos
están implementados; quedan las capturas finales del reto 4 y la preparación del
informe D1.

## Estado verificado

| Verificación | Resultado |
|---|---|
| `flutter --version` | Flutter 3.47.5 · Dart 3.13.4 (canal estable) |
| `flutter analyze` | Sin observaciones |
| `flutter test` | 80 pruebas aprobadas |
| `flutter test test/movements_bloc_test.dart` | 9 pruebas aprobadas |
| `flutter test test/movement_edit_test.dart test/movement_edit_widget_test.dart` | 11 pruebas del reto 1 aprobadas |
| `flutter test test/movements_saving_test.dart` | 7 pruebas del reto 2 aprobadas |
| `flutter test test/movements_error_test.dart` | 8 pruebas del reto 3 aprobadas |
| `flutter test test/movements_filter_test.dart test/movements_filter_widget_test.dart` | 14 pruebas del reto 4 aprobadas |
| `flutter build apk --debug` | APK Android compilado correctamente |
| Plataforma | Android (`applicationId` `pe.edu.unsaac.wallet_unsaac`) |

Comprobación automática: 29/11/2026. Punto de partida: commit `28b1c44`, rama de
trabajo `sesion-02`, análisis sin observaciones y **21 pruebas** aprobadas. La guía
parte de 13; este proyecto ya tenía pruebas adicionales de los retos anteriores.
Se agregan las 14 pruebas del taller (9 del Bloc y 5 de igualdad), 2 del
repositorio y 3 de interfaz: **21 + 14 + 2 + 3 = 40** al cerrar el taller.
El reto 1 agrega 8 pruebas de entidad/repositorio/Bloc y 3 de interfaz:
**40 + 11 = 51**. El estudiante informó haber realizado las capturas de la
verificación del taller antes de comenzar este reto.
El reto 2 agrega 5 pruebas de estado/Bloc y 2 de interfaz: **51 + 7 = 58**.
El reto 3 agrega 5 pruebas de estado/Bloc y 3 de interfaz: **58 + 8 = 66**.
El reto 4 agrega 11 pruebas de estado/Bloc y 3 de interfaz: **66 + 14 = 80**.

> Firebase se configuró para Android con el proyecto `wallet-unsaac-a72ed` y la
> aplicación mostró «Firebase: conectado». Esto confirma la inicialización de
> `firebase_core`; el saldo y los movimientos siguen siendo datos locales.
> El archivo `android/app/google-services.json` está excluido de Git: consulta
> las instrucciones de configuración antes de compilar una copia nueva.

## Requisitos

- Flutter 3.44.9 o superior (canal estable) y Dart 3.12.2 o superior.
- Android Studio con SDK de Android y un emulador con Google Play, o un
  dispositivo físico con depuración USB.
- Git.
- Para configurar Firebase: una cuenta de Google, Firebase CLI y FlutterFire CLI.

## Puesta en marcha

Configura Firebase según la sección siguiente antes de compilar Android por
primera vez; después ejecuta:

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

La app abre con datos de demostración: saldo `S/ 1,274.60` y siete movimientos.

### Funciones del taller de la Sesión 2

- **Ingreso** agrega un movimiento de demostración de S/ 150.
- **Egreso** agrega un movimiento de demostración de S/ 25.50.
- El icono de papelera elimina el movimiento por su identificador.
- El menú superior **Vaciar historial** solicita confirmación. Cancelar conserva
  los datos; confirmar deja la lista vacía y los totales en cero.
- Deslizar para actualizar vuelve a cargar el resumen actual; no restaura la
  semilla. Reiniciar la aplicación sí restaura los siete datos de demostración.
- Desde el reto 3, un fallo inicial muestra vista de error y SnackBar con
  **Reintentar**; si había contenido válido, se conserva la lista y se muestra
  el aviso con el mensaje de la operación fallida.

### Reto 1 de la Sesión 2 — edición de movimientos

Desarrollado en la rama `reto-1` desde `sesion-02`. Cada movimiento tiene una
acción de lápiz **Editar**; tocar la fila también abre el formulario. El título
y monto se precargan, **Cancelar** descarta los cambios y **Guardar** envía un
único `MovementUpdated` con la copia del movimiento. El monto acepta punto o coma
decimal, debe ser positivo y tener hasta dos decimales; el título no puede quedar
vacío. El formulario mantiene solo sus controladores y validación de entrada.

Decisiones de implementación:

- `Movement.copyWith` permite cambiar título, categoría, monto, tipo y fecha;
  no recibe `id`. La copia mantiene el identificador y no modifica el original.
- `updateMovement` busca el índice por id y reemplaza en ese mismo índice.
  No elimina/reinserta ni agrega un duplicado. Si el id ya no existe, lanza una
  excepción sin modificar la lista; el Bloc emite un mensaje estable de fallo.
- El repositorio devuelve otro snapshot inmutable. El saldo se recalcula en
  `WalletSummary`, sin cálculos en la pantalla ni una segunda carga.
- El diálogo devuelve el movimiento editado; la pantalla comprueba
  `context.mounted` y envía el evento. El Bloc utiliza el mismo patrón `_execute`
  del taller, sin `Loading` durante la edición. Desde el reto 3, un fallo conserva
  la lista y muestra un SnackBar.
- El importe aparece debajo de la categoría para dejar espacio a los botones
  de editar/eliminar en pantallas pequeñas; conserva el ocultamiento por privacidad.

| Criterio de aceptación | Evidencia automática |
|---|---|
| El id no cambia | `copyWith` sin parámetro id; pruebas de copia y edición desde el tile. |
| El saldo cambia en el dominio | Editar un egreso de 20 a 35 cambia el saldo de 70 a 55 en la prueba del Bloc. |
| La prueba falla si no se actualiza | Se exige la lista completa con el nuevo título/monto y la secuencia exacta `Ready`. |
| No hay duplicados y la posición se conserva | Se edita el movimiento central, se verifican los ids en orden y la cantidad antes/después. |

Para capturar el reto 1, reinicia normalmente la app y ejecuta:

```powershell
flutter analyze
flutter test test/movement_edit_test.dart test/movement_edit_widget_test.dart
flutter test
flutter run -d emulator-5554
```

Si ya hay una sesión de `flutter run`, detén esa sesión con `q` antes de volver a
ejecutar. Si el dispositivo tiene otro id, usa el que muestre `flutter devices`.
En el cierre del reto 1 se registraron las **11 pruebas del reto** y las **51 del
proyecto** (commit `0e283de`). En la app, la secuencia de capturas fue:

1. Inicio: **S/ 1,274.60**, siete registros y Sueldo de prácticas primero.
2. Lápiz de Sueldo de prácticas: formulario precargado con título y **1200.00**.
3. Cambiar título a **Sueldo corregido**, monto a **1300.50** (o **1300,50**) y
   guardar: saldo **S/ 1,375.10**, ingresos **S/ 1,870.50**, siete registros y el
   movimiento editado en la misma posición.
4. Reabrir, cambiar algún valor y pulsar Cancelar: se conserva el resultado anterior.
5. Opcional: intentar guardar título vacío o monto 0 para mostrar la validación.

El estudiante informó haber realizado las capturas manuales del reto 1 antes de
comenzar el reto 2.

### Reto 2 de la Sesión 2 — guardado visible con copyWith

Desarrollado en la rama `reto-2` desde `sesion-02`, después de integrar el reto 1.
`MovementsReady` incorpora `final bool isSaving`, inicialmente `false`, y un
`copyWith` que conserva el resumen y el indicador cuando no se proporcionan.
`props` incluye ambos campos: cambiar el indicador genera otro estado, mientras
que una copia idéntica no produce una emisión repetida.

Al recibir `MovementAdded` desde `Ready`, el Bloc emite una copia con
`isSaving: true` **antes** de consultar al repositorio. La pantalla conserva el
saldo y la lista, muestra una barra lineal con **Guardando…** y desactiva Ingreso
y Egreso durante la espera para impedir altas repetidas desde esos botones. Al
terminar emite un nuevo `Ready` con el resumen actualizado e `isSaving: false`.
La interfaz no muta el estado ni calcula totales.

Decisión ante un error: se utiliza `MovementsFailure`, permitido por la consigna,
para conservar el contrato de errores y reintento. Desde el reto 3, ese estado
incluye el último contenido válido con `isSaving: false`: se retira el indicador,
se mantiene la lista y se muestra un SnackBar con el mensaje de registro.

| Criterio de aceptación | Evidencia en `test/movements_saving_test.dart` |
|---|---|
| La lista no desaparece durante el guardado | El repositorio espera un `Completer`; se comprueban lista, saldo y contador antes de completarlo. |
| Secuencia completa | Se exige exactamente `[Ready(isSaving: true), Ready(isSaving: false)]`, con el resumen correspondiente en cada uno. |
| No se repiten emisiones equivalentes | Desde `Ready(isSaving: true)`, la copia equivalente se suprime y solo se espera el resultado final. |
| Estado inmutable | `copyWith` deja intacto el original; la igualdad distingue el cambio de `isSaving`. |

Las pruebas usan semilla fija, repositorios en memoria y un `Completer`, sin red
ni esperas de duración arbitraria. También cubren el fallo y la recuperación de
los botones al terminar el guardado.

Para tus capturas de esta parte, ejecuta:

```powershell
flutter analyze
flutter test test/movements_saving_test.dart
flutter test
flutter run -d emulator-5554 --dart-define=LATENCIA_MS=3000
```

`LATENCIA_MS` configura la latencia de demostración en la raíz de la app; si se
omite, continúa en **350 ms**. Con 3000 ms también se demora la carga inicial.
Espera a que aparezcan los datos y toma estas capturas desde un inicio limpio:

1. Saldo **S/ 1,274.60** y siete registros.
2. Pulsa **Ingreso**: captura **Guardando…**, la barra lineal, el saldo anterior
   y los movimientos todavía visibles. Los botones de alta quedan desactivados.
3. Tras tres segundos: desaparece el indicador, el saldo pasa a **S/ 1,424.60** y
   hay ocho registros; los botones vuelven a estar disponibles.
4. En el cierre del reto 2 (commit `72cc41d`) se capturaron `No issues found!`,
   las **7 pruebas del reto** y las **58 totales**.

Detén la ejecución previa con `q` antes de iniciar con este parámetro. Para volver
a la latencia normal, detén y ejecuta sin `LATENCIA_MS`. El estudiante informó
haber terminado las capturas del reto 2 antes de comenzar el reto 3.

### Reto 3 de la Sesión 2 — error visible y reintento

Desarrollado en la rama `reto-3` desde `sesion-02`. Un
`BlocListener<MovementsBloc, MovementsState>` escucha únicamente los nuevos
`MovementsFailure` mediante `listenWhen: (previous, current) =>
current is MovementsFailure && previous != current`. Muestra un único SnackBar
con el mensaje estable y una acción **Reintentar** que envía `MovementsStarted`.
Cambiar el tema o reconstruir widgets no vuelve a generar el aviso.

Decisiones de implementación:

- `MovementsFailure.previousReady` conserva el último estado válido, incluida su
  igualdad por valor; no se guarda una copia del resumen en variables de la pantalla.
  El Bloc captura ese contenido antes de la operación y desactiva `isSaving`
  al conservarlo. También se retiene si vuelve a fallar la recarga del reintento.
- Sin contenido previo se muestra la vista de error inicial; con contenido se
  mantiene la lista, el saldo y las acciones. Esto cubre fallos de alta, baja,
  edición y limpieza. No se modifica el contrato del dominio.
- **Reintentar recarga el resumen**; no repite una escritura. Tras recuperar la
  vista, el usuario puede volver a pulsar Ingreso si desea registrar el movimiento.
- `WalletApp(repository: ...)` permite inyectar el contrato para las pruebas sin
  inicializar Firebase ni depender de la red. La dependencia inyectada tiene
  prioridad sobre el repositorio demo y las opciones de simulación.
- Las pruebas del reto 2 se mantienen; su caso de error ahora comprueba también
  el contenido conservado y el SnackBar. La semántica de los estados de éxito
  y del indicador de guardado no cambia.

| Criterio de aceptación | Evidencia en `test/movements_error_test.dart` |
|---|---|
| Un aviso por fallo nuevo | Al fallar una baja, cambiar el tema no duplica el SnackBar; al descartarlo no queda otra copia en cola ni reaparece al reconstruir. |
| El reintento envía el evento correcto | Pulsar la acción del SnackBar incrementa las lecturas de 1 a 2 y recupera `Ready`, sin repetir el alta. |
| No se pierde la lista en un fallo de alta | Se verifican el título anterior, saldo S/ 1,274.60, siete registros e `isSaving: false`. |
| Sin red | Repositorios en memoria inyectados; fallos controlados, fechas fijas y latencia cero. |

Para capturar el **fallo de alta con la lista visible**, detén la ejecución
anterior con `q` y ejecuta:

```powershell
flutter run --dart-define=SIMULAR_ERROR_ALTA=true
```

Si se solicita un dispositivo, selecciona el emulador Android. La simulación
falla una sola vez por instancia y no inserta el movimiento fallido:

1. Captura el inicio con **S/ 1,274.60** y siete registros.
2. Pulsa **Ingreso**: captura el aviso **No se pudo registrar el movimiento.**,
   la acción **Reintentar**, el mismo saldo y la lista todavía visible.
3. Pulsa **Reintentar**: se recarga el resumen y se mantienen los siete registros.
4. Pulsa **Ingreso** otra vez: ahora se registra y el saldo pasa a
   **S/ 1,424.60**, con ocho registros.

Para capturar el **fallo inicial**, detén y ejecuta por separado:

```powershell
flutter run --dart-define=SIMULAR_ERROR=true
```

Captura la vista de error inicial junto con su SnackBar, pulsa Reintentar y
captura la recuperación de los siete datos demo. Para las evidencias automáticas:

```powershell
flutter analyze
flutter test test/movements_error_test.dart
flutter test
```

Al cierre del reto 3 (commit `84e9a2f`): análisis sin observaciones,
**8 pruebas del reto** y **66 totales**.
La compilación `flutter build apk --debug` también se comprueba antes del commit.
Al terminar, ejecuta `flutter run` sin las opciones de error para volver al modo
normal. El estudiante informó haber completado las capturas del reto 3 antes
de comenzar el reto 4.

### Reto 4 de la Sesión 2 — filtro por tipo con BlocSelector

Desarrollado en la rama `reto-4` desde `sesion-02`. Los tres `FilterChip`
**Todos**, **Ingresos** y **Egresos** envían `MovementsFilterChanged`. Se muestra
el contador completo con Todos y un contador visible/total en los otros filtros,
por ejemplo **3 de 7 registros**. El saldo y los totales siempre incluyen todos
los movimientos. Si el filtro no tiene coincidencias, se muestra un mensaje
específico sin perder los totales.

Decisiones de implementación:

- `MovementFilter` pertenece a presentación. `MovementsReady` incluye `filter`
  (por defecto `all`), lo conserva en `copyWith` y lo incorpora en `props`.
  El getter `visibleMovements` devuelve una lista inmutable según el tipo.
  `WalletSummary` y el contrato del repositorio no tienen filtros.
- El Bloc cambia el filtro solo en `Ready`; en Initial, Loading o Failure ignora
  el evento, según la consigna. Repetir el mismo filtro no emite otro estado.
- Al terminar una operación se conserva la selección más reciente. Esto cubre
  el alta, incluso cuando se agrega un tipo oculto, y el cambio de filtro durante
  un guardado pendiente. La recarga y el reintento también conservan la selección.
- `_MovementsList` usa `BlocSelector` para observar `Ready` o el contenido válido
  conservado en Failure. El `buildWhen` del builder principal excluye cambios
  que solo afectan al filtro, por lo que **BalanceCard no se reconstruye**.
  Una prueba de widget comprueba que la instancia de BalanceCard es la misma
  antes y después de seleccionar cada filtro.
- Los controles permiten adaptar su distribución al ancho con `Wrap`. Las
  pruebas anteriores de edición/eliminación desplazan la lista hasta el icono
  cuando queda fuera de la pantalla, manteniendo sus mismas expectativas.
- El orden de los movimientos sigue siendo el del repositorio; filtrar no
  reordena ni modifica los datos. El filtro vuelve a Todos al reiniciar la app.

| Criterio de aceptación | Evidencia automática |
|---|---|
| El saldo total no cambia al filtrar | Tres pruebas independientes para ingresos, egresos y todos; mismo resumen, saldo, ingresos y egresos. |
| Se conserva el filtro al agregar | Prueba de la secuencia de guardado, caso de tipo oculto y cambio de selección durante un Future pendiente. |
| BlocSelector evita reconstruir el saldo | La prueba de interfaz exige la misma instancia de BalanceCard tras cada selección. |
| Tres pruebas independientes aprobadas | Cada prueba de tipo construye un Bloc nuevo con semilla fija y repositorio sin latencia. |

Capturas finales: detén la ejecución anterior con `q`, ejecuta normalmente y
parte de la semilla inicial (sin opciones de simulación de errores):

```powershell
flutter run
```

1. **Todos:** siete registros, saldo **S/ 1,274.60**, ingresos **S/ 1,770.00** y
   egresos **S/ 495.40**.
2. **Ingresos:** **3 de 7 registros**, solo ingresos y los mismos tres totales.
3. **Egresos:** **4 de 7 registros**, solo egresos y los mismos tres totales.
4. Vuelve a **Ingresos** y pulsa **Ingreso**: se conserva el filtro, aparecen
   **4 de 8 registros** y el saldo actualizado es **S/ 1,424.60**.
5. Opcionalmente pulsa **Egreso** sin cambiar de filtro: aparecen **4 de 9
   registros**, el egreso no se muestra y el saldo global es **S/ 1,399.10**.
6. Para comprobar el retorno a la lista completa, pulsa Todos: nueve registros.

Si no se ven los botones, desplaza la pantalla. Para las capturas de terminal:

```powershell
flutter analyze
flutter test test/movements_filter_test.dart test/movements_filter_widget_test.dart
flutter test
```

Resultados: **No issues found!**, **14 pruebas del reto** y **80 totales**.
La compilación `flutter build apk --debug` también se verifica antes del commit.
Las capturas manuales del reto 4 quedan pendientes del estudiante; las de las
partes anteriores ya fueron reportadas como realizadas.

### Retos conservados de la Sesión 1

1. **Tema persistente:** el botón de tema recorre claro → oscuro → sistema. El
   modo se guarda con `shared_preferences` y se carga antes de `runApp`.
2. **Saldo privado:** el botón de ojo oculta o muestra el saldo y los importes.
   La preferencia dura mientras la aplicación está abierta.
3. **Estados del saldo:** la pantalla ahora utiliza `MovementsBloc` para carga,
   éxito, error y reintento. `BalanceCubit` y sus pruebas unitarias se conservan
   como referencia de la sesión anterior; ya no se inyecta en la aplicación.
4. **Color semilla:** el botón de paleta permite elegir granate, azul, verde o
   violeta en los modos claro y oscuro. El color dura durante la sesión y vuelve
   al granate al reiniciar la aplicación.

Para mostrar el error del reto 3 y probar el reintento, ejecuta:

```bash
flutter run --dart-define=SIMULAR_ERROR=true
```

La primera carga falla de forma simulada. Pulsa **Reintentar** para cargar los
datos de demostración. Para el inicio normal, ejecuta `flutter run` sin esa opción.

### Conectar Firebase (paso de la sesión)

La configuración actual corresponde al proyecto `wallet-unsaac-a72ed` y al
paquete Android `pe.edu.unsaac.wallet_unsaac`. Para configurar una copia con tu
propio proyecto:

1. Crear o elegir un proyecto en <https://console.firebase.google.com/>.
2. Instalar [Firebase CLI](https://firebase.google.com/docs/cli?hl=es) e iniciar
   sesión con `firebase login`.
3. Instalar FlutterFire CLI y ejecutar la configuración desde esta carpeta:

```bash
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android
```

4. Seleccionar tu proyecto y aceptar la sustitución de `lib/firebase_options.dart`.
   FlutterFire registra o reutiliza la aplicación Android y genera también
   `android/app/google-services.json`.
5. Ejecutar `flutter run` en Android. La tarjeta inferior debe mostrar
   «Firebase: conectado». La inicialización no verifica lectura o escritura en
   Firestore, que aún no se utiliza en esta sesión.

En Windows, si `flutterfire` no se reconoce tras instalarlo, añade a la sesión
actual de PowerShell la carpeta de ejecutables de Dart y repite el comando:

```powershell
$env:Path += ";$env:LOCALAPPDATA\Pub\Cache\bin"
```

El `applicationId` se cambia en `android/app/build.gradle.kts`. Si se modifica,
hay que registrar de nuevo la app en Firebase Console y repetir
`flutterfire configure`.

## Estructura del proyecto

```text
lib/
├── main.dart                      # ensureInitialized → Firebase → runApp
├── app.dart                       # providers, MaterialApp y tema
├── firebase_options.dart          # configuración generada por FlutterFire
├── core/
│   ├── config/
│   │   ├── firebase_bootstrap.dart
│   │   └── firebase_status.dart
│   ├── theme/
│   │   ├── app_theme.dart         # ColorScheme.fromSeed (claro/oscuro)
│   │   ├── theme_preferences.dart # lectura y guardado del modo
│   │   ├── theme_cubit.dart       # lógica del tema
│   │   └── theme_state.dart       # estado inmutable con Equatable
│   └── utils/
│       └── money.dart             # formato de soles y fechas
└── features/
    └── wallet/
        ├── domain/
        │   ├── entities/
        │   │   ├── movement.dart
        │   │   └── wallet_summary.dart
        │   └── repositories/
        │       └── wallet_repository.dart
        ├── data/
        │   └── repositories/
        │       └── in_memory_wallet_repository.dart
        └── presentation/
            ├── blocs/movements/
            │   ├── movements_event.dart   # inicio, alta, baja y limpieza
            │   ├── movements_state.dart   # Initial, Loading, Ready, Failure
            │   └── movements_bloc.dart    # un manejador por evento
            ├── cubit/
            │   ├── balance_cubit.dart / balance_state.dart # referencia Sesión 1
            │   └── privacy_cubit.dart / privacy_state.dart
            ├── pages/
            │   └── wallet_home_page.dart
            └── widgets/
                ├── balance_card.dart
                ├── firebase_status_card.dart
                ├── movement_tile.dart
                └── seed_color_selector.dart
```

La regla de dependencia es unidireccional:

```text
presentation → domain ← data
```

- `presentation` conoce `domain`, nunca `data`.
- `data` implementa las interfaces de `domain`.
- `domain` no importa Flutter, Firebase ni HTTP.

El diagrama editable está en [`docs/arquitectura.md`](docs/arquitectura.md).

## Flujo BLoC de la sesión

```text
Usuario pulsa Ingreso
        ↓
WalletHomePage → add(MovementAdded(movement))
        ↓
MovementsBloc → WalletRepository.addMovement(movement)
        ↓
InMemoryWalletRepository → copia inmutable del WalletSummary actualizado
        ↓
MovementsBloc → emit(MovementsReady(summary))
        ↓
BlocBuilder + switch exhaustivo → saldo y lista actualizados
```

| Evento | Operación del contrato | Secuencia de estados |
|---|---|---|
| `MovementsStarted` | `loadSummary()` | `Loading → Ready` o `Loading → Failure` |
| `MovementAdded` | `addMovement(movement)` | Desde Ready: `Ready(isSaving: true) → Ready(isSaving: false)` o `Failure` |
| `MovementUpdated` | `updateMovement(movement)` | `Ready` o `Failure` |
| `MovementRemoved` | `removeMovement(id)` | `Ready` o `Failure` |
| `MovementsCleared` | `clearMovements()` | `Ready` o `Failure` |
| `MovementsFilterChanged` | Ninguna: solo estado de presentación | Copia de `Ready` con otro filtro; fuera de Ready se ignora |

El constructor fija `Initial`; aún no ha comenzado la carga. Solo
`MovementsStarted` emite `Loading`, incluida una recarga o un reintento. Las
mutaciones mantienen el contenido durante la espera. `Equatable` compara
entidades, resumen y estados: eliminar un id inexistente desde `Ready` no emite
un estado duplicado. Los mensajes de fallo son constantes del Bloc; ninguna
excepción técnica se presenta al usuario.

`RepositoryProvider<WalletRepository>` está por encima de `MultiBlocProvider`.
El Bloc recibe el contrato mediante `context.read`, usa `lazy: false` y comienza
con `MovementsStarted`. La pantalla no importa datos ni consulta el repositorio.
Los providers están por encima de `MaterialApp` para conservar su estado al
cambiar el tema.

El flujo simple del tema se mantiene para contrastar Cubit y Bloc:

```text
Usuario pulsa el icono de tema
        │
        ▼
context.read<ThemeCubit>().toggle()      (evento / intención)
        │
        ▼
ThemeCubit.emit(ThemeState(mode: ...))   (nuevo estado inmutable)
        │
        ▼
BlocBuilder<ThemeCubit, ThemeState>       (escucha el stream)
        │
        ▼
MaterialApp(themeMode: state.mode)        (nueva interfaz)
```

`ThemeCubit` expresa la intención con un método; `MovementsBloc` utiliza eventos
explícitos para distinguir las cinco operaciones asíncronas y la selección del
filtro, que se resuelve sin consultar el repositorio.

## Decisiones de diseño

1. **Estado inmutable con `Equatable`.** `ThemeState` implementa `props`, de
   modo que BLoC puede comparar estados por valor y evitar reconstrucciones
   innecesarias.
2. **`ThemeMode` en el estado.** Permite claro, oscuro y «seguir al sistema»
   sin añadir banderas redundantes.
3. **Repositorio abstracto.** `WalletRepository` aísla la fuente de datos. En
   la Sesión 5 se reemplaza `InMemoryWalletRepository` por Firestore sin tocar
   la pantalla.
4. **Firebase defensivo.** `FirebaseBootstrap` distingue credenciales ausentes,
   inicialización correcta y error. La app nunca se queda en pantalla blanca.
5. **Permiso de Internet en el manifiesto principal.** La plantilla de Flutter
   solo lo declara en `debug` y `profile`; sin el permiso en `main`, un APK de
   release no puede hablar con Firebase ni con una API REST.
6. **Configuración de Firebase.** `firebase_options.dart` contiene identificadores
   de configuración del proyecto, no claves de administración. El archivo
   `google-services.json`, `key.properties` y los almacenes de claves están en
   `.gitignore`.
7. **Igualdad e inmutabilidad.** `Movement.props` incluye todos los campos y
   `WalletSummary.props` incluye la lista completa. El repositorio copia la semilla
   y devuelve snapshots con `List.unmodifiable`: una operación posterior no
   altera un estado anterior. Los constructores de las entidades siguen siendo
   `const`; al construir resúmenes fuera del repositorio se deben usar listas
   constantes o inmutables.
8. **Una sola fuente de totales.** El repositorio devuelve el resumen actualizado
   en cada operación. El Bloc no repite una lectura y la pantalla no calcula el
   saldo. `WalletSummary` calcula ingresos menos egresos.
9. **Vida del manejador.** `_execute` espera la operación y comprueba
   `emit.isDone` antes y después del `await` para evitar emitir al terminar un
   manejador cerrado o cancelado. No guarda el `Emitter` en campos.

## Pruebas incluidas

| Archivo | Qué verifica |
|---|---|
| `test/movements_filter_test.dart` | 11 pruebas del reto 4: tipos, inmutabilidad, igualdad, estados ignorados, supresión, alta, recarga y filtro durante guardado pendiente. |
| `test/movements_filter_widget_test.dart` | 3 pruebas del reto 4: selector sin reconstruir saldo, filtro conservado con altas y ausencia de coincidencias. |
| `test/movements_error_test.dart` | 8 pruebas del reto 3: contexto del error, fallos de mutaciones, reintento, SnackBar y lista conservada sin red. |
| `test/movements_saving_test.dart` | 7 pruebas del reto 2: copyWith, igualdad, secuencia de alta, error, supresión y guardado en interfaz. |
| `test/movement_edit_test.dart` | 8 pruebas del reto 1: copia e identidad, edición en el repositorio, id ausente, actualización del Bloc, supresión y fallo. |
| `test/movement_edit_widget_test.dart` | 3 pruebas del reto 1: edición desde el tile, cancelación y validación sin red. |
| `test/movements_bloc_test.dart` | 9 pruebas: inicial, carga, alta, baja, supresión, limpieza y errores de lectura, alta y baja. |
| `test/movements_state_test.dart` | 5 pruebas de igualdad: entidad, resumen, Ready, tipos de estado y mensaje de error. |
| `test/movements_widget_test.dart` | 3 pruebas: acciones y saldo, cancelar/confirmar limpieza y pantalla de 360 px. |
| `test/theme_cubit_test.dart` | Persistencia del modo, ciclo del tema y paleta. |
| `test/privacy_cubit_test.dart` y `test/privacy_widget_test.dart` | Privacidad, selección de color y conservación del resumen. |
| `test/balance_cubit_test.dart` | Referencia del Cubit de la Sesión 1: carga, éxito, fallo, reintento y cierre. |
| `test/balance_widget_test.dart` | Pantalla migrada a MovementsBloc: carga, error inicial y reintento. |
| `test/wallet_summary_test.dart` | Cálculo de ingresos, egresos y saldo en el dominio. |
| `test/money_format_test.dart` | Formato `S/ 1,274.60` y fechas `dd/mm/aaaa`. |
| `test/in_memory_wallet_repository_test.dart` | Totales demo, copia de semilla, snapshots inmutables y aislamiento entre instancias. |
| `test/widget_test.dart` | Saldo visible y cambio de `themeMode` al pulsar el botón. |

## Errores frecuentes

| Síntoma | Causa probable | Solución |
|---|---|---|
| «Firebase: no configurado» | Configuración ausente o plataforma no configurada | Ejecutar `flutterfire configure --platforms=android` y reiniciar la app en Android. |
| `FirebaseException: API key not valid` | `applicationId` distinto al registrado | Registrar la app con el mismo `applicationId` y regenerar opciones. |
| La app funciona en debug pero no en release | Falta `INTERNET` en el manifiesto principal | Verificar `android/app/src/main/AndroidManifest.xml`. |
| `UnsupportedError` de plataforma | Se ejecutó en iOS/escritorio | La plantilla es solo Android (decisión de la unidad). |
| Gradle falla por ruta con acentos | Ruta del proyecto con caracteres no ASCII | Mover el proyecto a una ruta ASCII, por ejemplo `~/dev/wallet_unsaac`. |

> Nota de entorno: en algunos equipos con Flutter 3.44.9, `flutter analyze`
> falla si la ruta del proyecto contiene acentos. Es un problema del servidor de
> análisis, no del código. Para verificarlo, copie el proyecto a una ruta ASCII.

## Evidencias del taller para el informe D1

El taller quedó registrado en el commit `0345d95` con 40 pruebas. El estudiante
informó haber realizado las capturas antes de comenzar el reto 1. La tabla
siguiente conserva la secuencia original como referencia; la versión actual
tiene 80 pruebas y los cuatro retos implementados. Las evidencias de cada reto
están en su respectiva sección.

Capturas correspondientes al punto de cierre del taller:

| Evidencia | Acción y resultado esperado |
|---|---|
| Análisis | `flutter analyze`: `No issues found!`. |
| Suite completa | `flutter test`: `+40: All tests passed!`. |
| Bloc | `flutter test test/movements_bloc_test.dart`: `+9: All tests passed!`. |
| Inicio | Saldo S/ 1,274.60, ingresos S/ 1,770.00, egresos S/ 495.40 y 7 registros. |
| Alta de ingreso | Desde el inicio, pulsar Ingreso: saldo S/ 1,424.60 y 8 registros. |
| Alta de egreso | A continuación, pulsar Egreso: saldo S/ 1,399.10 y 9 registros. |
| Baja | Eliminar Sueldo de prácticas: saldo S/ 199.10 y 8 registros. |
| Confirmación | Menú → Vaciar historial. Capturar el diálogo; Cancelar debe conservar los datos. |
| Lista vacía | Confirmar Vaciar: 0 registros, saldo e ingresos/egresos en S/ 0.00. |
| Error y reintento | Reiniciar con `flutter run --dart-define=SIMULAR_ERROR=true`; capturar el error y después la recuperación al pulsar Reintentar. |

Para repetir la secuencia desde la semilla, detén e inicia la app; hot reload y
deslizar para actualizar conservan los movimientos de la instancia actual.
Al finalizar la demostración de error, reinicia sin `SIMULAR_ERROR`.

Dos decisiones que se pueden explicar en el informe: devolver el resumen desde
cada operación evita una lectura adicional; copiar la semilla y devolver listas
inmutables protege los estados anteriores. La tabla de eventos permite explicar
el recorrido interfaz → evento → Bloc → repositorio → estado → interfaz.

El PDF se entrega como `D1_Apellido_Nombre_IF616BIN.pdf`, con capturas de análisis,
pruebas y aplicación, explicación de dos decisiones y declaración de uso de IA.
Los retos se desarrollaron en `reto-1`, `reto-2`, `reto-3` y `reto-4`, cada uno con
pruebas y commit descriptivo, e integración en `sesion-02`. Después de las capturas
finales falta preparar el PDF del informe con las evidencias y datos del estudiante.

### Uso de IA en esta implementación

Se utilizó Codex para leer la guía, generar y adaptar código, escribir pruebas,
ejecutar comprobaciones y actualizar documentación. La revisión personal del
estudiante y su explicación del código quedan pendientes; la asistencia incluyó
generación de implementación, no solo consulta de documentación. La declaración
del informe debe reflejar el trabajo realmente realizado y revisado.

## Referencias

- Collantes Valer, Y. (2026). *Guía de aplicación — Sesión 2: Primer flujo BLoC y pruebas unitarias*. UNSAAC, IF616BIN.
- Angelov, F. (2025). *bloc_test 10.0.0*. https://pub.dev/packages/bloc_test
- Angelov, F. (2026). *equatable 3.0.0*. https://pub.dev/packages/equatable

- Bloc Library. (2026). *Bloc library documentation*. https://bloclibrary.dev/
- Google. (2026). *Flutter documentation*. https://docs.flutter.dev/
- Google. (2026). *Firebase documentation*. https://firebase.google.com/docs
- Google. (2026). *Build and release an Android app*. https://docs.flutter.dev/deployment/android
- Jiménez, A. (s. f.). *Curso de Flutter con Firebase*. Platzi. https://platzi.com/cursos/flutter-firebase/

## Licencia y uso académico

Material elaborado para el curso IF616AIN de la UNSAAC. El código puede usarse
libremente con fines académicos; se agradece citar la fuente.
