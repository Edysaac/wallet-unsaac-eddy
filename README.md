# Wallet UNSAAC — Sesión 10

## Taller S10: firma y distribución local

Rama `sesion-10`, desde el cierre de S9. Alcance acordado: realizar la preparación
local sin las operaciones que requieren Play Console ni el reto 1 de publicación
pública. No se afirma que la aplicación esté publicada o instalada desde Play.

Base comprobada: **324 pruebas aprobadas y analyze limpio**. Versión del taller:
**10.0.0+10**. Se configuró firma release con un almacén PKCS12 local ignorado,
se generó el AAB ofuscado y se validó con bundletool 1.18.3. El APK universal
verifica firmas v2/v3 y su certificado coincide con la clave release.
Los paquetes se generan bajo `build/app/outputs/`, no se suben a Git.

```powershell
flutter pub get
flutter analyze
flutter test
flutter build appbundle --flavor prod --dart-define-from-file=config/prod.example.json --release --obfuscate --split-debug-info=build/symbols/prod
```

Antes de compilar, configurar localmente Firebase y la firma mediante
[la plantilla sin secretos](android/key.properties.example). No incorporar el
archivo local del token GitHub al paquete distribuible. Los símbolos deben
respaldarse fuera de `build/` y fuera del equipo antes de limpiar.

La app release se instaló y abrió en el emulador; su login encontró un problema
TLS de la red inspeccionada por Avast. Se mantuvo la validación TLS y el estudiante
continuó las capturas en celular. No se declara que ese login haya pasado en el
emulador. La tarjeta GitHub autenticada queda sin configurar al no distribuir un
PAT; requiere adaptación antes de considerarla operativa en un producto público.

### Documentación local y evidencias

- [Publicación: comandos, ficha, datos, privacidad e incidencias](docs/publicacion.md).
- [Checklist: completado, pendiente y excluido](docs/checklist_publicacion.md).
- [Manual de usuario](docs/manual_usuario.md).
- [Manual técnico y preparación de sustentación](docs/manual_tecnico.md).
- [Guion del video](docs/guion_video.md).
- [Estructura del póster](docs/poster.md).

Los textos de ficha y privacidad son borradores locales, no formularios enviados.
Contacto/retención, identidad gráfica y mecanismo de eliminación de cuenta están
pendientes para una eventual publicación. Video y póster final requieren sus
evidencias reales; disponer de un guion no equivale a haberlos producido.
No se incluye E3, que el estudiante desarrolla aparte.

### Retos S10

| Reto | Estado |
| --- | --- |
| 1. Publicación pública controlada | Excluido por alcance acordado |
| 2. Integración continua | Implementada en `sesion-10-reto-2`; ejecución alojada pendiente |
| 3. Flavors dev/prod | Implementados en `sesion-10-reto-3`; verificación local y de paquetes |

El [reto 2](docs/integracion_continua.md) añade
[GitHub Actions](.github/workflows/flutter-ci.yml): calidad automática sin secretos
y build release manual después de aprobar calidad. El AAB y los símbolos se
verifican y conservan como un artefacto cifrado; no se suben contraseñas ni el
workspace. La implementación se valida localmente; configurar secrets, publicar
la rama y ejecutar los jobs realmente en GitHub sigue pendiente. No depende de
Play Console ni realiza despliegues.

El [reto 3](docs/entornos.md) separa `pe.edu.unsaac.wallet_unsaac.dev` (cuentas y
movimientos solo en memoria, sin Firebase) de `pe.edu.unsaac.wallet_unsaac`
(Firebase actual). Ambas variantes pueden coexistir. DEV muestra un banner y un
aviso de datos locales; no utilizar allí las credenciales reales de Wallet.
PROD es el flavor predeterminado y conserva su identidad/firma anteriores.

```powershell
flutter run --flavor dev --dart-define-from-file=config/dev.example.json
flutter run --flavor prod --dart-define-from-file=config/prod.example.json
```

Los ejemplos de configuración no contienen secretos. El flavor nativo y APP_ENV
deben coincidir; URL y clave opcional se inyectan mediante dart-define. DEV no
utiliza un segundo Firebase cloud: es un entorno local aislado. Las consultas
meteorológicas siguen siendo servicios públicos de solo lectura. La base pasó
de 324 a **334 pruebas Flutter aprobadas**, con analyze limpio. El CI de esta rama
construye explícitamente prod y verifica su nueva ruta de AAB.

### Cierre local de S10

El estudiante confirmó las capturas de los retos. `sesion-10` reúne el taller y
los retos 2 y 3 mediante avance directo, conservando sus ramas independientes:

| Rama | Contenido |
| --- | --- |
| `sesion-10` | Cierre integrado del alcance local |
| `sesion-10-reto-2` | CI antes de flavors, commit `0f62fca` |
| `sesion-10-reto-3` | Dev/prod y compatibilidad CI, commit `0f7da42` |

No se crea una rama ficticia del reto 1 excluido. Las capturas confirmadas pero
no adjuntas aún no se consideran revisadas ni incorporadas a un informe Word.
La subida de las tres ramas, configuración de secrets y ejecución real del CI
continúan pendientes. La integración local no modifica main ni publica paquetes.

## Registro de la sesión 9

## Taller S9: pruebas, rendimiento y seguridad

Rama `sesion-09`, desde el cierre publicado de S8 (`c2b1387`). Paso 1:
dependencias resueltas, análisis sin incidencias y 314 pruebas aprobadas.
Capturas de la base confirmadas por el estudiante.

### Pasos 2 a 6: dependencias, mocks y casos límite

Se declara `mocktail: ^1.0.5` como dependencia directa de desarrollo y
`integration_test` desde el SDK. `bloc_test: ^10.0.0` ya estaba declarado.
Son herramientas de prueba, no dependencias de producción.

Diez pruebas nuevas en cuatro archivos:

| Archivo | Casos |
| --- | --- |
| test/mocktail_auth_bloc_test.dart | Login, credenciales rechazadas, sesión por stream y cierre voluntario; secuencias de estados y llamadas verificadas |
| test/mocktail_weather_bloc_test.dart | Éxito y timeout inicial con motivo/mensaje, una llamada por evento |
| test/dashboard_edge_test.dart | Filtro sin coincidencias y saldo negativo; coherencia de indicadores y series |
| test/weather_failure_messages_test.dart | Todos los motivos emiten mensaje de dominio; mensaje de red exacto y distinto de timeout/TLS |

Se adaptaron los ejemplos a los contratos reales del proyecto: el login solo
se confirma si currentUser coincide y el cierre voluntario conserva su motivo,
sin confundirse con expiración. No se modifica el código de producción para
acomodar los mocks. Las pruebas nuevas no inicializan Firebase ni consultan
Open-Meteo; repositorios simulados permiten comprobar respuestas y llamadas.
El timeout inicial no usa caché, respetando el comportamiento añadido en S7.

```powershell
flutter test test/mocktail_auth_bloc_test.dart test/mocktail_weather_bloc_test.dart test/dashboard_edge_test.dart test/weather_failure_messages_test.dart
flutter analyze
flutter test
```

La base acumulada es 314 y se añaden 10: el resultado esperado de este paso es
324, no 89 como en el proyecto de referencia. Verificación ejecutada: 324 pruebas
aprobadas y flutter analyze sin incidencias. Capturas de esta etapa confirmadas.
El perfilado y la revisión local de seguridad están documentados más abajo;
no se afirma una revisión por pares no realizada.

### Paso 7: integración en Android

`integration_test/app_test.dart` utiliza IntegrationTestWidgetsFlutterBinding y
la WalletApp real en dispositivo: formulario de acceso, AuthBloc, router, shell,
billetera, indicadores y gráficas. Inicia con la cuenta de demostración de
InMemoryAuthRepository y un resumen determinista en memoria (ingreso 300 y
egreso 50); no inicia Firebase ni utiliza credenciales reales. Es integración
de la aplicación en Android, no una validación del backend Firebase o REST.

El flujo comprueba login visible, acceso, saldo 250, navegación al Panel,
PieChart y BarChart con los importes exactos, desplazamiento hasta ambas
gráficas y filtro Egresos con saldo -50. Se liberan providers/repositorios al
terminar. No se sustituye el dispositivo por una prueba de widget de escritorio.

```powershell
flutter test integration_test/app_test.dart -d emulator-5554
```

La integración se contabiliza aparte de las 324 pruebas unitarias/widget.
Resultado ejecutado en Medium Phone, emulator-5554, Android 17/API 37:
**1 integración aprobada (All tests passed!)**. flutter analyze sin incidencias.
Captura del resultado de integración confirmada por el estudiante.
El comando instala una compilación de prueba: para volver a los datos reales
se ejecuta nuevamente la aplicación normal.

Incidencia de entorno: Java rechazó el certificado HTTPS al descargar la
dependencia Android de integration_test. La comprobación fuera del entorno
restringido reprodujo el fallo. Se preparó una copia temporal del almacén de
confianza estándar del JDK, añadiendo el certificado local ya configurado para
el equipo, y se seleccionó solo para el proceso mediante JAVA_TOOL_OPTIONS.
No se desactivó TLS, no se modificó el almacén global ni se incorporó el
certificado al repositorio. Este ajuste es local, no un requisito general del
proyecto ni una protección de la aplicación publicada.
Se ignora android/build/, salida generada por las herramientas Android; no se
incluyen compilaciones ni el almacén temporal de confianza en Git.

### Paso 8: cobertura

```powershell
flutter test --coverage
python tool/coverage_summary.py
```

Medición ejecutada: 324 pruebas aprobadas; **2450/2797 líneas (87,59 %)** en
81 archivos registrados, sin exclusiones manuales. La integración se cuenta
aparte. Hay 14 archivos Dart ausentes del LCOV que no se consideran cubiertos.
El resumen reproducible no requiere paquetes Python adicionales ni crea logs.
El [reporte de cobertura](docs/cobertura.md) explica capas, brechas, exclusiones
y prioridades. LCOV se genera en coverage/lcov.info, ignorado en Git.
Capturas de cobertura confirmadas por el estudiante.
Tras el cambio del paso 10, la medición se regeneró: **2451/2798 (87,60 %)**,
con las mismas 324 pruebas aprobadas; se añadió una línea ejecutable del wrapper.

### Paso 9: perfilado inicial

Aplicación en profile con AUTH_LOCAL=true, siete movimientos de demostración,
Medium Phone x64 API 37 e Impeller. El estudiante proporcionó una captura con
44 FPS de promedio y el frame 653: Raster Jank Detected, Paint 2,1 ms y Raster
25,6 ms. No se confunde Paint con el tiempo total de UI ni se extrapola el
resultado del emulador a un dispositivo físico.
El [informe de rendimiento](docs/informe_rendimiento.md) registra la evidencia
y limitaciones. Con Trace paints se observó Paint 40,4 ms y Raster 7,2 ms en
el frame 741; ese registro instrumentado no se compara directamente con el inicial.

### Pasos 10 y 13: intervención y reporte de rendimiento

Se añadió un RepaintBoundary por tarjeta gráfica tras observar PAINT en el
viewport del panel. La captura posterior sin Trace paints muestra 49 FPS,
frame 296 sin jank, Paint 0,2 ms y Raster 9,3 ms, frente a 44 FPS y frame 653
con Raster 25,6 ms de la observación inicial. Persisten otros frames rojos.
Se conserva por ahora el aislamiento, sin afirmar causalidad demostrada,
ganancia sostenida ni eliminación del jank a partir de frames diferentes.
El informe detalla entorno, flujo, evidencias, decisión y límites. No se
añadió compute para un problema de repintado/raster con siete movimientos.

### Pasos 11 y 12: revisión local de seguridad y ofuscación

La [revisión de seguridad](docs/seguridad.md) documenta reglas por UID,
validaciones, auditoría, exclusión Git de credenciales, transporte y firma.
Contiene los comandos release con --obfuscate y --split-debug-info; no se
afirma que se haya generado una compilación release ofuscada.
Hallazgos: evitar distribuir PAT personal embebido, configurar firma release
propia y comprobar reglas publicadas. El texto aportado por el estudiante en
respuesta a esa revisión coincide con firestore.rules; captura visual confirmada.
No se leyó el contenido del archivo
local del token, no se rotaron credenciales ni se desplegaron reglas.
La revisión por pares independiente (paso 14) sigue pendiente. Los escaneos
completos del historial se abordarán en el reto 3; las pruebas de reglas del
reto 1 están descritas a continuación.

### Reto 1 S9: pruebas de reglas automatizadas

Rama `sesion-09-reto-1`. Se conservaron los 12 casos de S6 y se añadieron 8:
lectura propia explícita, lectura y creación sin sesión, creación ajena,
campo obligatorio ausente, campo extra, monto cero y título vacío. Los casos
negativos mantienen los demás datos y auditoría válidos para aislar su causa.
Resultado: **20/20 aprobadas**, código 0 y emulador detenido automáticamente.
No son 20 pruebas nuevas sobre las 12 antiguas, ni se suman al total Flutter.

```powershell
npm ci --prefix test/firestore_rules
powershell -NoProfile -File tool/test_firestore_rules.ps1
```

El script usa configuración separada, puerto 8088 y proyecto demo-wallet-audit.
Rechaza hosts no locales; no se invoca deploy ni se usa el proyecto real.
Los archivos internos del emulador se generan en una carpeta temporal fuera
del proyecto. No se crean registros de comandos en el repositorio.
El [detalle del reto](test/firestore_rules/README.md) incluye requisitos,
versiones, instalación TLS local, casos, comparación manual y limitaciones.
La evidencia manual muestra reglas publicadas; la suite valida repetiblemente
el archivo local, sin confirmar por sí sola qué está desplegado.
Capturas del taller y del resultado del reto 1 confirmadas.

### Reto 2 S9: benchmark de cálculo del Panel

Rama `sesion-09-reto-2`. El [benchmark](tool/benchmark_dashboard.dart) genera
1000 y 10000 movimientos deterministas. Ejecuta la calculadora real completa,
con 20 calentamientos y 40 muestras por vía/tamaño, alternando el orden.
Comprueba resultados conocidos y equivalencia de todas las series fuera del
cronómetro. Compara directo con Isolate.run, equivalente a compute en nativo,
incluyendo arranque/transferencia/retorno. No usa red ni mide renderizado.

```powershell
New-Item -ItemType Directory -Force build/benchmarks | Out-Null
dart compile exe tool/benchmark_dashboard.dart -o build/benchmarks/dashboard_benchmark.exe
& ./build/benchmarks/dashboard_benchmark.exe
```

Primera medición AOT Windows: medianas directo/isolate de 0,374/0,871 ms con
1000 y 2,316/4,944 ms con 10000. El [reporte del benchmark](docs/benchmark_dashboard.md)
incluye p95, media, metodología y límites. Se mantiene el cálculo directo para
la carga actual; el isolate tuvo mayor latencia total en ambas cargas. Eso no
descarta su utilidad para liberar UI en cargas mayores: hay que medir Android.
No se modificó el Panel ni se añadieron pruebas Flutter para inflar el conteo.
Captura de la salida de ambas cargas confirmada por el estudiante.

### Reto 3 S9: escaneo de secretos

Rama `sesion-09-reto-3`. Gitleaks 8.30.1 oficial con checksum del ZIP verificado.
El binario portable se conserva en .tools/gitleaks/, excluido de Git.

```powershell
python tool/scan_secrets.py
```

El ejecutor escanea parches de todas las referencias locales y una instantánea
de archivos existentes versionados/no ignorados. No inspecciona credenciales
locales ignoradas ni todo el disco. Redacta valores y solo presenta metadatos;
los reportes temporales se eliminan y no se crean .log dentro del proyecto.

Resultado: **20 apariciones históricas y 5 actuales**, exclusivamente regla
gcp-api-key en lib/firebase_options.dart. No se detectó PAT ni clave privada
en el alcance escaneado. Las coincidencias son configuración cliente Firebase,
no automáticamente una credencial secreta. El estudiante aportó la captura de
Credenciales y lista restringida Android de 25 APIs, sin Generative Language API.
Se documenta la clasificación y queda revisar mínimo privilegio de APIs no
usadas antes de publicar. No se identificó una credencial privada que deba
rotarse a partir de esas detecciones; no se garantiza ausencia absoluta.
Se conserva código de
salida 1 y los avisos: no se ocultan con excepciones ni se declara cero secretos.
No se rotaron claves ni se reescribieron ramas sin verificar una exposición real.
El [informe de escaneo](docs/escaneo_secretos.md) contiene proceso, requisitos,
hallazgos, limitaciones del historial binario y acciones ante secretos confirmados.

### Cierre técnico y publicación de S9

La rama sesion-09 integra taller y retos sin reescribir el historial. Se
conservan los puntos de entrega:

| Rama | Commit del reto |
| --- | --- |
| sesion-09-reto-1 | 6e6717d |
| sesion-09-reto-2 | 2a5f55e |
| sesion-09-reto-3 | 671b803 |

Resultados comprobados: 324 pruebas Flutter unitarias/widget, una integración
Android aprobada por separado, 20 pruebas JavaScript de reglas en emulador,
análisis limpio y cobertura Dart actualizada 2451/2798 (87,60 %).
Benchmark AOT y comparación visual de rendimiento documentados con sus límites.
Escaneo: 20 apariciones históricas y 5 actuales de configuración Firebase,
clasificadas y conservadas como avisos, sin declarar cero secretos.
Capturas de cada etapa confirmadas por el estudiante.

No se marca D5 íntegramente cerrado: revisión por pares independiente pendiente;
firma release propia, restricciones de aplicación y mínimo privilegio de APIs
quedan como tareas previas a distribución. La ofuscación se documentó, no se
afirma una compilación ofuscada ejecutada. El informe Word individual queda
pendiente de elaboración; los reportes técnicos Markdown ya están disponibles.

## Historial: sesión 8

## Taller S8: panel, indicadores y gráficas

Rama `sesion-08`, creada desde el cierre publicado de S7 (`0b2d585`).
Paso 1: dependencias resueltas, análisis limpio y 285 pruebas de base.
Las 79 pruebas de referencia de la guía no sustituyen la suite acumulada.
No se generan archivos .log de comandos en la carpeta del proyecto.

### Pasos 2 a 5: biblioteca y cálculo en el dominio

Se declara una sola biblioteca de gráficas: `fl_chart: ^1.3.0` (resuelta en
1.3.2 por pub). No se agregó otra dependencia de visualización.
`DashboardCalculator`, `DashboardFilter`, `DashboardData`, `CategoryTotal` y
`MonthlyTotal` no importan Flutter, Firestore ni fl_chart.

El filtro se aplica antes de sumar y agrupar. Admite todos/ingresos/egresos y
un rango inclusivo de días de calendario: el día final incluye también sus
últimos segundos y microsegundos. Se excluyen siempre las marcas deletedAt.
Categorías vacías se muestran como Sin categoría; se recortan espacios externos.
Las categorías se ordenan de mayor a menor importe (empates por nombre), y los
meses por año y mes, no alfabéticamente. Las series devueltas son inmutables.

Los indicadores corresponden al resultado filtrado:

| Indicador / serie | Definición |
| --- | --- |
| Ingresos | Suma de importes de movimientos income seleccionados |
| Egresos | Suma de importes de movimientos expense seleccionados |
| Saldo | Ingresos menos egresos del período/tipo seleccionados |
| Conteo | Número de movimientos activos incluidos |
| Categorías | Suma de importes y conteo por categoría, sin compensar signos |
| Meses | Dos sumas por año-mes: ingreso y egreso |

Con Todos, el circular representa participación de importes de ambos tipos;
no se presenta como gasto ni como saldo neto. Para ver solo gastos se elige
Egresos. El Panel no modifica los filtros ni el saldo global de Billetera.

### Pasos 6 a 10: panel, gráficas y navegación

DashboardPage observa el mismo MovementsBloc que Billetera. No crea un
repositorio, suscripción Firestore ni una segunda fuente financiera.
Los filtros viven en el estado de su pestaña. Se distinguen carga, error con
Reintentar panel, vacío de filtros y datos. Si un fallo conserva previousReady,
se muestra ese resumen con aviso y reintento en vez de destruir el contenido.
Los controles permiten elegir tipo, rango de fechas y Quitar fechas sin perder
el tipo seleccionado. No se borran ni se crean datos financieros para la demo.

El circular tiene porcentajes dentro del sector solo desde el 8 %, leyenda con
todas las categorías y sus montos, colores derivados de Material 3 y contraste
de texto. En celular se apilan gráfica y leyenda para mantener legibilidad.
Las barras muestran dos valores por mes, eje Y desde cero, maxY con 25 % de
margen, etiquetas de mes/año y grilla horizontal. Si hay muchos meses, el eje X
se desplaza horizontalmente. Debajo se muestran los valores exactos en texto
para que la información no dependa solo del color o del tooltip.

`/dashboard` es una ruta privada de StatefulShellRoute.indexedStack. Se conservan
las funciones anteriores con cuatro destinos: Billetera, Panel, Perfil y Ajustes.
El shell existente vive en lib/core/router/shell_scaffold.dart, por lo que se
modifica allí y no se crea otro shell duplicado. Sin sesión, Panel redirige al
login. Las pilas y filtros se conservan al alternar pestañas.
La preferencia existente de privacidad también se respeta: al ocultar montos,
se ocultan indicadores numéricos y gráficas, sin destruir los datos calculados.

### Pasos 11 y 12: pruebas y rendimiento

Se añaden nueve pruebas del calculador y ocho del panel/navegación: totales,
orden de categorías y meses entre años, tipo y rango combinados, día final
inclusivo, papelera, vacío, normalización y listas inmutables; indicadores y
gráficas, selección de fechas por UI, carga/error/reintento, cambios del Bloc,
privacidad, estado entre pestañas y acceso protegido. La prueba previa de Ajustes
se actualizó para esperar cuatro destinos, conservando las comprobaciones
anteriores. **302 pruebas Flutter aprobadas** y **flutter analyze limpio**.

Justificación de rendimiento: una pasada O(n) para agregar y ordenación de
categorías/meses, no de todas las filas. BlocSelector observa resumen y estado
visible, no los cambios de búsqueda de Billetera. El resultado agregado se
reutiliza mientras no cambie WalletSummary ni DashboardFilter. Los gráficos
reciben series agregadas y no la lista de movimientos. Las pruebas comprueban
la identidad del resultado reutilizado al cambiar búsqueda, repetir un filtro
y alternar privacidad. No se añadieron isolates ni una caché global ilimitada.
No se afirma una medición de FPS/tiempos ni un benchmark que no se haya ejecutado.

```powershell
flutter analyze
flutter test
flutter test test/dashboard_calculator_test.dart test/dashboard_page_test.dart
flutter run -d emulator-5554 --dart-define-from-file=config/github.local.json
```

### Documentación y verificación técnica del taller

- [x] Dependencia, dominio y calculadora separados de la UI.
- [x] Indicadores coherentes con tipo y fechas.
- [x] Circular por categoría y barras por mes con leyendas y vacío.
- [x] Pestaña Panel privada sin quitar Ajustes.
- [x] Pruebas, análisis y justificación de rendimiento.
- [x] Confirmación de capturas del panel, filtros, vacío y verificación.
- [x] Tres retos en ramas independientes y capturas confirmadas.

### Reto 1: saldo acumulado por día

Rama `sesion-08-reto-1`. DailyBalance y DashboardData.byDay calculan la serie
en el dominio: una suma con signo por día de calendario, orden cronológico y
acumulación desde cero, después de aplicar tipo, fechas y exclusión de papelera.
Se representa el cierre de cada día con movimientos; no se crean filas para
días sin actividad. El último punto coincide con el saldo filtrado. No incluye
el saldo histórico previo al rango seleccionado.

LineChart muestra puntos y una línea escalonada que conserva el último cierre
hasta el siguiente día con actividad. Las distancias X corresponden a días
reales, no a posiciones equidistantes. Admite saldos negativos, un solo día,
saldo cero y vacío, sin ejes degenerados. Incluye fechas y montos exactos en
texto y tooltip; se oculta junto a las demás gráficas con privacidad.
Se reutilizan el Bloc, filtros y agregado existentes, sin otra consulta de red.

Cuatro pruebas nuevas verifican datos conocidos desordenados con varias horas
del mismo día, cambio de año, negativos, filtros y papelera, listas inmutables,
coherencia final, coordenadas, privacidad, vacío y un día de saldo cero.
Verificación: 306 pruebas aprobadas y flutter analyze sin incidencias.
Capturas del reto 1 confirmadas por el estudiante.

### Reto 2: variación mensual de egresos

Rama `sesion-08-reto-2`. ExpenseComparison calcula en el dominio
`(actual - anterior) / anterior * 100`. Compara meses calendario completos,
incluido el cambio de enero a diciembre del año anterior; solo egresos activos.
Mes de referencia: fecha final del filtro o, sin ella, mes más reciente con
movimientos activos. No se sustituye el mes anterior sin registros por otro
mes más antiguo. La tarjeta explica que esta comparación independiente no
recorta días ni aplica el filtro de tipo del resto del panel.

Ambos meses en cero: 0 %, sin cambios. Anterior cero y actual positivo:
sin base porcentual (no se inventa 100 % ni infinito). Actual cero con anterior
positivo: -100 %. Se muestran flechas, porcentaje con signo, texto de aumento,
disminución o estabilidad y ambos importes. Sin actividad se informa el vacío.
La privacidad oculta también esta tarjeta. El cálculo se reutiliza con el
resumen/filtro y no consulta nuevamente Firestore.

Pruebas de aumento conocido, disminución, igualdad, ceros, cambio de año,
papelera, ingresos excluidos, meses sin registros y representación visual;
comprobaciones del panel para cambio de fechas y privacidad.
Verificación: 311 pruebas aprobadas. Capturas del reto 2 confirmadas.

### Reto 3: categorías y totales en CSV

Rama `sesion-08-reto-3`. Se utiliza la alternativa de portapapeles de la guía,
sin añadir dependencias. El botón Copiar categorías en CSV exporta exactamente
DashboardData.byCategory: respeta tipo y fechas, orden y exclusión de papelera.
Formato: cabecera `categoria,total`, coma como separador, totales con dos
decimales y punto sin moneda/separador de miles, filas CRLF y categorías entre
comillas dobles. Las comillas internas se duplican; se conservan Unicode,
comas y saltos de línea. Categorías que podrían ser fórmulas se prefijan con
apóstrofo solo en la copia CSV, sin alterar los datos originales.

Solo se copian categorías y totales; no títulos, fechas de movimientos, IDs,
credenciales, datos personales, comparación mensual ni series diarias.
La explicación aparece junto al botón. Al ocultar montos o no haber datos se
deshabilita copiar; mientras copia se evita repetir la operación. Se informa
el éxito o el fallo recuperable del portapapeles. No genera archivos ni envía
datos a servicios externos; el usuario puede pegar el texto donde decida.

Pruebas de formato exacto, filtros, vacío, escape de caracteres y fórmulas,
integridad del agregado, copia, privacidad, fallo y reintento.
Verificación: 314 pruebas aprobadas y flutter analyze sin incidencias.
Capturas del reto 3 confirmadas por el estudiante.

### Cierre de la sesión 8

La rama sesion-08 integra taller y tres retos. Se conservan los puntos de
entrega sesion-08-reto-1 (449323d), sesion-08-reto-2 (6337bce) y
sesion-08-reto-3 (1d43f52). Todas las capturas fueron confirmadas por el
estudiante; se reservarán espacios para insertarlas en el informe Word.
Resultado final: 314 pruebas aprobadas, análisis limpio y aplicación Android
compilada e instalada. No se generaron archivos .log de comandos.

Capturas sugeridas: indicadores/circular, barras y leyenda, filtro de tipo,
rango de fechas y un rango sin movimientos; resultados de analyze y test.
No se han implementado todavía línea acumulada, comparación mensual ni CSV.

Referencia de biblioteca: https://pub.dev/packages/fl_chart/versions/1.3.0
Los apartados siguientes conservan el historial de las sesiones anteriores.

## Historial: Sesión 7

## Cierre de implementación S7

Taller, verificación manual y tres retos completados; capturas confirmadas por
el estudiante. Integración fast-forward en `sesion-07` sin reescribir ni eliminar
las ramas de los retos. Resultado: **285 pruebas Flutter aprobadas**, análisis
sin observaciones y APK debug compilado e instalado. No se modificaron las
reglas de Firestore durante S7. Sus 12 pruebas de S6 son un antecedente separado,
no se contabilizan como pruebas nuevas de esta sesión.

| Rama conservada | Implementación |
| --- | --- |
| sesion-07 | Taller y cierre integrado de los tres retos |
| sesion-07-reto-1 | 6952571: segunda fuente REST de calidad del aire |
| sesion-07-reto-2 | afcb0bc: caché en memoria y dato desactualizado |
| sesion-07-reto-3 | 77202cb: servicio autenticado GitHub y errores 401/403 |

Evidencias confirmadas: clima real y error/recuperación sin red, segunda fuente
y atribución, clima en caché diferenciado del dato en línea, rechazo 401,
perfil GitHub autenticado con token local y resultados de análisis/pruebas.
Las capturas permanecen en poder del estudiante para el informe. La revisión
entre pares y la defensa personal no se declaran realizadas automáticamente.

Las cuatro ramas S7 fueron publicadas en GitHub el 25/12/2026 a petición
del estudiante, conservando las ramas independientes. No se incluye `config/github.local.json`, el certificado
local ni un APK con credenciales personales en Git. Falta preparar el informe
editable con la plantilla usada en sesiones anteriores e insertar las imágenes.

## Reto 3 S7: servicio autenticado (GitHub REST)

Rama `sesion-07-reto-3`. Se eligió `GET https://api.github.com/user`, un endpoint
autenticado de solo lectura. GithubProfile, contrato, mapper, repositorio, Bloc
y tarjeta viven separados del clima, calidad del aire y movimientos.
Solo se muestran login, nombre opcional y número de repositorios públicos;
no se conservan correo, datos de repositorios privados ni JSON completo.

### Configuración y transporte

ApiConfig lee `GITHUB_API_TOKEN` con String.fromEnvironment. El repositorio envía
`Authorization: Bearer` en la cabecera, nunca en la URL. Añade Accept de GitHub,
User-Agent y X-GitHub-Api-Version=2026-03-10. El host HTTPS es fijo y se desactivan
redirecciones para no reenviar la credencial a otro origen. Timeout: 8 segundos
para envío y lectura completa. Las peticiones son manuales, sin reintentos
invisibles; si falta el token ni siquiera se contacta al servidor.

| Caso | Mensaje / comportamiento |
| --- | --- |
| Token ausente | Configurar token siguiendo las instrucciones; cero peticiones |
| 401 | Token inválido, vencido o revocado; sin reintento automático |
| 403 | Acceso denegado; revisar permisos, restricciones o límites; sin reintento automático |
| 5xx | Servicio temporalmente no disponible |
| Red / timeout / TLS | Mensaje específico, sin exponer la excepción de transporte |
| JSON inválido | No se muestra perfil inventado |

La tarjeta distingue Initial/Loading/Ready/Failure y permite Reintentar GitHub.
Ni los mensajes ni los estados muestran el token o el cuerpo crudo del error.
No se usa la clave de Open-Meteo como credencial de GitHub.

### Configurar la credencial real localmente

1. Crear un personal access token fine-grained de prueba en la cuenta propia,
   con caducidad corta. Este endpoint no requiere permisos adicionales de un
   token fine-grained: no conceder escritura ni acceso innecesario a repositorios.
2. Se entrega la plantilla `config/github.local.example.json` sin credenciales.
   La copia `config/github.local.json` es exclusivamente local y está ignorada
   por Git. Si no existe, copiar la plantilla; no sobrescribir una copia ya configurada.
3. Editar localmente el valor GITHUB_API_TOKEN en esa copia. No pegar el valor
   en el chat, README, pruebas, capturas ni comandos guardados en el historial.
4. Detener la app y ejecutar desde la raíz:

```powershell
flutter run -d emulator-5554 --dart-define-from-file=config/github.local.json
```

Dart-define-from-file suministra el mismo String.fromEnvironment de dart-define.
Cambiar la clave requiere una nueva ejecución; hot reload no cambia esos valores.
La clave no se guarda en SharedPreferences, en el caché del clima ni en Firestore.
Un valor compilado puede extraerse del APK: para este ejercicio se usa un token
limitado y temporal. No distribuir un APK que contenga un token personal;
para una aplicación distribuida se necesita un flujo de autenticación adecuado.

### Restricción y rotación

Elegir caducidad corta, permisos mínimos y propietario/recurso limitado al crear
el token. Para rotarlo: generar un nuevo token con igual o menor privilegio,
actualizar SOLO el archivo local, recompilar y comprobar GET /user; después
revocar el anterior en GitHub Settings > Developer settings > Personal access
tokens. Si se expone un token, revocarlo sin esperar a las capturas. Al terminar
la demostración, revocarlo y volver a compilar sin credenciales personales.
Un 403 no implica siempre token incorrecto: puede responder a restricciones
o a cuotas; repetir solicitudes sin corregir la causa no lo soluciona.

Fuentes oficiales consultadas:
[GET usuario autenticado](https://docs.github.com/en/rest/users/users#get-the-authenticated-user)
y [gestión de tokens](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens).

### Pruebas y evidencia del reto 3

19 pruebas nuevas con MockClient, Bloc y widget: cabecera Bearer, host fijo,
sin redirecciones, token ausente, 200, 401/403 sin reintentos, 5xx, JSON/mapeo,
timeout/red/TLS y errores que no revelan credenciales. La integración mantiene
clima, aire y alta de movimientos con GitHub rechazado. Total acumulado:
**285 pruebas Flutter aprobadas** y flutter analyze sin observaciones.

```powershell
flutter test test/github_profile_repository_test.dart test/github_profile_bloc_test.dart test/github_profile_card_test.dart
flutter test
flutter analyze
```

Se comprobó un HTTP 401 real con una credencial ficticia y el estudiante
confirmó su captura. Después configuró su token en el archivo local ignorado,
comprobó el perfil autenticado real y confirmó la captura de éxito. El 403 se
verificó con MockClient/Bloc/widget, no se afirma una captura de 403 real.
Las capturas de análisis/pruebas también fueron confirmadas. No se leyó ni se
incluyó el valor del token real en los commits o en este documento.

## Reto 2 S7: caché del último clima válido

Rama `sesion-07-reto-2`. Se eligió la opción de caché **en memoria** permitida
por la guía. WeatherBloc conserva solo la entidad Weather de la última respuesta
válida mientras vive el Bloc. No se guarda JSON crudo, cabeceras, API keys ni
se escriben datos de clima en SharedPreferences o Firestore. Al cerrar/reiniciar
completamente la aplicación se pierde la caché; no se promete persistencia en disco.
La caché se aplica al clima; calidad del aire conserva su flujo independiente
del reto 1, sin caché añadida en esta etapa.

Cada consulta sigue intentando la red con la política acotada del taller.
Tras un fallo de red, timeout o servidor, si existe un Weather válido se emite
WeatherReady con isStale y el mensaje del fallo. La tarjeta mantiene temperatura,
condición, viento y fecha originales, muestra **Desactualizado · dato en caché**
y ofrece **Reintentar clima**. Una respuesta exitosa reemplaza la caché,
retira el aviso y se identifica como **Respuesta en línea**.

Un primer fallo sin caché sigue mostrando error y Reintentar, sin inventar datos.
Fallar varias veces no reemplaza el último dato válido. Una respuesta malformada,
una credencial rechazada o un error TLS no se ocultan con la caché: mantienen
el mensaje de error específico. La fecha mostrada es la observación del dato,
no una hora de actualización ficticia cuando falla la consulta.

La API key no se guarda porque no es un dato del clima, no es necesaria para
consultar Open-Meteo público y no debe mezclarse con contenido reutilizable.
String.fromEnvironment y Authorization continúan exclusivamente en configuración
y transporte; el objeto Weather no tiene ningún campo de credenciales.

### Verificación y capturas del reto 2

Siete pruebas nuevas cubren fallback por red/timeout/5xx, reintentos fallidos,
recuperación, fecha conservada, ausencia de caché previa, errores no ocultados,
sustitución por el último dato válido, pérdida al cerrar el Bloc y las marcas
distinguibles en la tarjeta. Suite acumulada: **266 pruebas Flutter aprobadas**;
flutter analyze sin observaciones.

```powershell
flutter test test/weather_cache_test.dart
flutter test
flutter analyze
```

Capturas del reto 2 confirmadas por el estudiante:

1. Con red, consultar clima y capturar Respuesta en línea.
2. Sin cerrar la app, desactivar la red solo del emulador, pulsar Actualizar
   clima y capturar los datos conservados con Desactualizado y Reintentar clima.
3. Restablecer la red, pulsar Reintentar clima y capturar Respuesta en línea
   sin aviso de caché. No es necesario que el valor cambie para verificar éxito.
4. Salida de flutter test y flutter analyze.

La prueba de desconexión del taller no sustituye estas capturas: ahora se
verifica específicamente que el dato siga visible y esté marcado como antiguo.
El reto 3 se desarrolla por separado en sesion-07-reto-3.

## Reto 1 S7: segunda fuente REST (calidad del aire)

Rama `sesion-07-reto-1`. Se integra un segundo endpoint público sin clave:
`https://air-quality-api.open-meteo.com/v1/air-quality`, distinto del endpoint
de pronóstico. Se eligió la calidad del aire, una de las opciones de la guía.
Fuente de datos para Cusco: CAMS Global Atmospheric Composition Forecasts,
expuesta por Open-Meteo; no es una medición de estación local.

- Dominio independiente: AirQuality, AirQualityRepository y AirQualityException.
- Mapper propio: valida current, fecha, PM10/PM2.5 no negativos y finitos y las
  unidades reales `μg/m³` del JSON; no confunde miligramos con microgramos.
- HTTP propio con Uri, latitude/longitude de Cusco, current=pm10,pm2_5,
  timezone=America/Lima y domains=cams_global. No envía clave ni Authorization.
- Timeout de 8 s y un reintento automático a los 400 ms para red/timeout/5xx.
  TLS, credenciales rechazadas, 404 y JSON inválido no se reintentan solos.
- AirQualityBloc y tarjeta propios, con inicio por Consultar aire, carga,
  éxito, error y Reintentar aire. No se consulta al abrir el panel.
- La configuración opcional `AIR_QUALITY_BASE_URL` no cambia OPEN_METEO_BASE_URL;
  cada repositorio, Bloc y botón mantiene su estado independiente.
- La UI conserva la tarjeta de clima, agrega calidad del aire antes de Firebase
  y muestra origen, unidades, hora UTC-5, naturaleza modelada y licencia.

### Origen y licencia

[Documentación de calidad del aire](https://open-meteo.com/en/docs/air-quality-api),
[licencia de Open-Meteo](https://open-meteo.com/en/licence) y
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
Los datos de la API se ofrecen bajo CC BY 4.0. Se atribuye Open-Meteo y
Copernicus Atmosphere Monitoring Service (CAMS), incluido el reconocimiento
CAMS ENSEMBLE exigido por la documentación; Cusco utiliza CAMS global.
La tarjeta identifica el origen, permite consultar las URLs de fuente/licencia
y declara el redondeo a un decimal. El software del proveedor tiene licencia
propia: no se confunde con la licencia de sus datos. Se usa el acceso público
sin clave para este ejercicio educativo, sin afirmar que su servicio alojado
sea gratuito para cualquier uso comercial.

### Criterio de aceptación y pruebas

La segunda fuente no rompe la primera ni el CRUD. La prueba de integración
mantiene clima exitoso mientras falla calidad del aire, crea/edita/elimina un
movimiento y recupera calidad del aire sin volver a consultar el clima.
MockClient cubre endpoint/parámetros/unidades, 200, reintento recuperable,
401/404/503, JSON/tipos/fecha/unidades inválidas, timeout, red y TLS.
Las pruebas de Bloc cubren inicio manual, éxito y fallo/recuperación.
Se añaden 16 pruebas: total 259 Flutter aprobadas; analyze sin observaciones.
Las pruebas anteriores de pantalla directa inyectan el nuevo contrato; una
prueba de formulario desplaza la lista antes de pulsar una fila diferida.

```powershell
flutter analyze
flutter test
flutter test test/air_quality_repository_test.dart test/air_quality_bloc_test.dart test/air_quality_card_test.dart
flutter run -d emulator-5554
```

Ejemplo para probar SOLO el error de la segunda fuente, sin cambiar el clima:

```powershell
flutter run -d emulator-5554 --dart-define=AIR_QUALITY_BASE_URL=https://host-invalido.example
```

Curl verificó el JSON real antes del mapper. Capturas del reto 1 confirmadas
por el estudiante: PM2.5/PM10 y atribución, clima y segunda fuente funcionando
juntos y resultados de análisis/pruebas.

## Taller S7: APIs REST y manejo de errores

Rama `sesion-07`, creada desde el cierre de S6 (`0204876`). Taller cerrado y capturas confirmadas; el reto 1 se desarrolla
en su rama independiente. Paso 1 verificado: dependencias resueltas, 219 pruebas
Flutter aprobadas y análisis sin observaciones. El total de referencia de la
guía no reemplaza nuestra suite acumulada.

### Pasos 2 a 6: dependencia, configuración, dominio y HTTP

Se declara `http: ^1.6.0` como dependencia directa. ApiConfig concentra la URL,
la clave opcional y Cusco (-13.5318, -71.9675). El dominio Weather y
WeatherRepository no importan HTTP ni JSON. OpenMeteoMapper valida current,
números finitos, viento no negativo, código entero y fecha interpretable;
una fecha inválida se rechaza, en lugar de inventar la hora actual.
Los códigos WMO se convierten a una condición legible.

Origen: [Open-Meteo](https://open-meteo.com/en/docs).
Endpoint: `https://api.open-meteo.com/v1/forecast`. GET mediante Uri.replace,
parámetros latitude, longitude, current (temperature_2m,
relative_humidity_2m, wind_speed_10m, weather_code), timezone=America/Lima;
cabecera Accept: application/json. Curl verificó una respuesta real antes
de implementar el mapper. Unidades de consulta predeterminadas: grados Celsius
y km/h; fecha observada en Cusco (UTC-5). La UI atribuye el origen a Open-Meteo.

| Motivo | Mensaje | Reintento automático |
| --- | --- | --- |
| Red | Sin conexión. Revisa tu red e inténtalo de nuevo. | Sí |
| Timeout | El servicio tardó demasiado. Inténtalo de nuevo. | Sí |
| 401 / 403 | El servicio rechazó la credencial de acceso. | No |
| 404 | No se encontró el recurso solicitado. | No |
| 5xx | El servicio externo no está disponible en este momento. | Sí |
| JSON / estructura inválida | La respuesta del servicio no tiene el formato esperado. | No |
| Otro estado | Ocurrió un error inesperado. (HTTP código) | No |

Política: timeout de 8 segundos por petición; un único reintento automático
tras 400 ms para errores transitorios (máximo dos intentos por acción).
La UI siempre permite reintentar manualmente tras un fallo. No se imprimen
respuestas, URLs con credenciales ni cabeceras Authorization. El cliente creado
por el repositorio se cierra al liberar su provider; los clientes inyectados
son responsabilidad del llamador.

### Pasos 7 a 12: Bloc, tarjeta, integración y pruebas

WeatherBloc expone Initial, Loading, Ready y Failure; WeatherRequested y
WeatherRetryRequested consultan el contrato, sin conocer HTTP. No se consulta
al construir la pantalla. Durante Loading se ignoran peticiones duplicadas.
WeatherCard aparece después de los movimientos y antes de FirebaseStatusCard.
Ofrece Consultar clima, temperatura/condición/viento/hora observada, Actualizar
clima y Reintentar. MovementsBloc y WalletRepository permanecen independientes:
un error del clima no altera el saldo ni impide el CRUD. La prueba de
integración agrega un movimiento mientras el clima falla y luego recupera
el clima sin cambiar el saldo financiero.

Pruebas: MockClient valida 200, parámetros y cabeceras, 500 recuperable,
401/403/404/400 y 5xx persistentes, JSON inválido, estructura/tipos/fecha,
timeout y red. Bloc verifica éxito, fallo, reintento y consultas duplicadas.
Widget verifica inicio manual, carga, éxito, fallo y desacoplamiento financiero.
Total: 24 pruebas nuevas incluidas en las 243 Flutter; no son adicionales
al acumulado. Las pruebas no dependen de la red real. Verificación automática:
243 pruebas aprobadas y flutter analyze sin observaciones.

```powershell
flutter analyze
flutter test
flutter test test/weather_repository_test.dart test/weather_bloc_test.dart test/weather_card_test.dart
flutter run -d emulator-5554
```

### Pasos 10 y 13: configuración y evidencia manual

```powershell
flutter run -d emulator-5554 --dart-define=OPEN_METEO_BASE_URL=https://host-invalido.example
```

La clave opcional se lee de OPEN_METEO_API_KEY mediante String.fromEnvironment;
Open-Meteo público no necesita clave, por lo que se deja vacía. No incluir valores
reales en el código, capturas ni README. Solo si se inyecta un valor se envía
Authorization: Bearer. Dart-define evita subir el valor al código fuente, pero
no convierte una credencial compilada en un secreto inaccesible.

**Evidencias del taller confirmadas por el estudiante**: tarjeta inicial,
clima real, análisis/pruebas, error sin red y reintento tras restablecerla.
La desconexión se limitó al emulador. El panel conservó los movimientos visibles;
las pruebas de integración cubren CRUD independiente del error REST.
Si se cambia dart-define hay que detener y ejecutar de nuevo; hot reload no
cambia la URL compilada. Una URL permanentemente inválida no se corrige con
Reintentar: hay que volver a la URL correcta.

### Confianza TLS local del emulador (25/12/2026)

La consulta Android falló con HandshakeException: el certificado local de
inspección HTTPS de Avast, ya configurado para Firebase, no se estaba usando
en Dart. DebugNetworkTrust carga del recurso Android workstation_root la CA
local opcional y la añade a la confianza estándar de Dart antes de los servicios.
El canal y Dart comprueban el modo debug; sin recurso no se modifica nada.
El certificado permanece en src/localDebug, ignorado por Git y fuera de release.
No se desactiva la validación TLS ni se aceptan certificados arbitrarios.

El repositorio ahora clasifica TlsException como secureConnection con mensaje
específico y sin reintento automático. Una prueba nueva cubre este caso.
Se comprobó en el emulador una respuesta real: 19.0 grados Celsius, llovizna,
viento 5.7 km/h, observación 25/12/2026 11:45 Cusco. Estos valores son una
observación de verificación, no datos fijos de la aplicación.
Resultado final: 243 pruebas Flutter aprobadas y análisis sin observaciones.
El estudiante confirmó las capturas y la prueba manual sin red y recuperación.

### Lista D4 del taller

- [x] HTTP, Uri, parámetros, timeout y errores traducidos.
- [x] JSON transformado a dominio y WeatherException.
- [x] Reintentos automáticos acotados y manuales.
- [x] Configuración con dart-define; clave pública innecesaria y no incrustada.
- [x] Firestore y servicio externo desacoplados.
- [x] Pruebas de repositorio, Bloc y tarjeta.
- [x] Capturas de clima exitoso, error sin red y recuperación confirmadas.
- [x] Verificación manual del taller confirmada por el estudiante.
- [ ] Insertar las imágenes en el informe; revisión personal/entre pares.

Documentación técnica consultada: [http 1.6.0](https://pub.dev/packages/http/versions/1.6.0)
y [Open-Meteo](https://open-meteo.com/en/docs). Los apartados siguientes conservan
el historial de las sesiones anteriores.

## Historial: Sesión 6

## Taller S6: CRUD reactivo y estados de interfaz

### Reto 3: papelera y restauración

Rama `sesion-06-reto-3`. Opciones del historial > Papelera abre una pantalla
independiente con stream, carga, vacío y error con reintento. Cada fila muestra
su ID y permite Restaurar. Durante la escritura se bloquean acciones repetidas;
un fallo conserva el registro y muestra un mensaje sin confirmar una restauración falsa.

restoreMovement está en el contrato y en los repositorios. En memoria elimina
la marca deletedAt mediante copia inmutable; en Firestore una transacción cambia
deletedAt a null y updatedAt al tiempo del servidor. No crea otro documento:
conserva ID, datos, createdBy y createdAt. Repetir una restauración es idempotente;
un ID inexistente falla. Los streams reconstruyen papelera y activos y se
actualiza el saldo. El modo local también recarga el Bloc al confirmar.

Verificación: flutter analyze sin observaciones, 219 pruebas Flutter aprobadas
y 12/12 pruebas de reglas en emulador local. Tres pruebas nuevas cubren el ciclo
eliminar/restaurar, saldo e ID, reconstrucción y reapertura de la pantalla, y
fallo sin perder el registro. Las reglas prueban restauración del propietario
con auditoría preservada y rechazo de otro usuario. No se modificaron las reglas
publicadas ni se requieren nuevos índices. Capturas del reto 3 confirmadas por el estudiante.

Evidencias sugeridas: movimiento activo con su ID, eliminación confirmada,
papelera con ese mismo ID, Restaurar, papelera vacía (si era el único eliminado),
movimiento de nuevo en activos con saldo recuperado y documento Firestore
con deletedAt null e ID sin cambios.

### Reto 2: búsqueda y filtro

Rama `sesion-06-reto-2`. El TextField busca fragmentos del título o categoría
sin distinguir mayúsculas y omite espacios en los extremos. Los ChoiceChip
Todos/Ingresos/Egresos combinan el tipo con la búsqueda. Solo cambia la lista:
los totales incluyen todos los movimientos activos, no solo las coincidencias.
La consulta se conserva al guardar, recargar y reconstruir el campo al desplazar
la lista. Sin coincidencias se muestra un mensaje; una billetera sin movimientos
conserva su estado vacío y la acción Crear movimiento.

El filtrado se realiza en memoria sobre el resumen recibido por watchSummary.
No se agregan consultas Firestore ni índices compuestos para este reto.
Tres pruebas nuevas cubren categoría/tipo/saldo, búsqueda de título y combinación
en la interfaz, y búsqueda sobre una billetera vacía. Validación: 216 pruebas Flutter
aprobadas y flutter analyze sin observaciones. Capturas del reto 2 confirmadas por el estudiante.

### Reto 1: edición optimista y rollback

Rama `sesion-06-reto-1`. La edición modifica la lista y el saldo inmediatamente,
antes de completar la escritura. `isSaving` mantiene el indicador Guardando y
bloquea nuevas acciones de fila desde la interfaz. Las escrituras se procesan
en orden. Al confirmar el repositorio, se retira el indicador; ante un fallo,
se emite Failure con el último resumen confirmado, sin dejar el valor ficticio.
Los cambios de otros movimientos recibidos por el stream se conservan durante
el rollback, y los filtros seleccionados se mantienen. Una edición sin cambios
no produce escrituras ni estados redundantes.

Firestore escucha cambios de metadatos y excluye snapshots con escrituras
pendientes: un cambio del caché local no se toma por una confirmación del servidor.
El optimismo se aplica a la edición; el alta conserva su flujo de guardado del
taller. Tres pruebas específicas cubren rollback, confirmación y cambio externo
durante una edición fallida. Suite completa: 213 pruebas Flutter aprobadas.
Las capturas del taller y su verificación fueron confirmadas por el estudiante.

Demostración reproducible para capturas:

```powershell
flutter run -d emulator-5554 --dart-define=SIMULAR_ERROR_EDICION=true
```

Este flag fuerza autenticación y repositorio **locales**, sin escribir en Firebase.
Acceder con `estudiante@unsaac.edu.pe` / `wallet123`. Editar un movimiento:
la primera actualización espera tres segundos y falla; la siguiente funciona.
Capturar antes, edición temporal con Guardando y valor anterior restaurado con
aviso de error. Para volver al modo normal detener y ejecutar sin el flag;
hot reload no cambia los dart-defines. Capturas del reto 1 confirmadas por el estudiante.

La rama `sesion-06` parte del cierre de S5. Se conserva la auditoría de servidor,
el aislamiento por UID y el borrado lógico. Los apartados de S5 que siguen
documentan las etapas anteriores. Base: 206 pruebas Flutter y 8 de reglas.

- Ingreso/Egreso abren `MovementFormSheet` con `showModalBottomSheet`, sin crear
  automáticamente movimientos de demostración. La misma hoja edita título,
  monto, categoría, tipo y fecha, preservando ID y metadatos de auditoría.
- El formulario devuelve Movement y no conoce Firebase ni el Bloc. Rechaza
  título vacío, montos cero/negativos/no finitos y más de dos decimales; admite
  coma decimal. Título y categoría respetan los límites de las reglas.
- La pantalla despacha MovementAdded o MovementUpdated al guardar. Cancelar
  no envía escrituras. Al eliminar se muestra título y confirmación: la acción
  mueve a la papelera, no destruye físicamente el documento conservado desde S5.
- BlocConsumer separa presentación y SnackBars; BlocSelector limita los cambios
  del saldo y filtros. `ListView.builder` construye filas bajo demanda con claves
  ValueKey por ID. Carga, vacío con Crear movimiento, datos y error/reintento
  siguen siendo estados distinguibles. Se conserva el router al cambiar tema.
- Firestore sigue consumiéndose mediante watchSummary y emit.forEach. Las
  escrituras mantienen su validación de reglas y auditoría; no se reemplazan
  por un set que sobrescriba createdAt o createdBy.

Validación del taller: 210 pruebas Flutter (206 previas + tres de formulario
y confirmación + una del ciclo CRUD reactivo) y 10 pruebas de reglas separadas
(ocho previas más rechazo de monto negativo y de tipo desconocido).
Las pruebas anteriores se adaptaron a la apertura del formulario y a la
confirmación; los datos esperados se introducen explícitamente por los campos.

```powershell
flutter analyze --no-pub
flutter test test/movement_form_test.dart test/movements_reactive_crud_test.dart --no-pub
flutter test --no-pub
```

Cierre S6: capturas del taller, verificación y tres retos confirmadas por el
estudiante. Taller y retos integrados en `sesion-06`, conservando por separado
`sesion-06-reto-1`, `sesion-06-reto-2` y `sesion-06-reto-3`.
Resultado final: 219 pruebas Flutter y 12 pruebas de reglas aprobadas;
flutter analyze sin observaciones. Las capturas permanecen en poder del
estudiante para completar el informe; no se incorporan automáticamente al repositorio.

## Cierre de implementación S5

Taller y tres retos integrados en `sesion-05`. Resultado: **206 pruebas Flutter**
y **8 pruebas de reglas** en Firestore Emulator, por separado; analyze sin
observaciones y APK debug compilado e instalado. El estudiante confirmó las
capturas de cada etapa. Las reglas de auditoría se publicaron en la base del
curso; la suite de seguridad corre en `demo-wallet-audit`, sin tocar datos reales.

| Rama / etapa | Commit de implementación |
|---|---|
| Taller Firestore | `c1ce10b` |
| Verificación del taller | `03b2739` |
| `sesion-05-reto-1`: consulta mensual | `02dafef` |
| `sesion-05-reto-2`: papelera | `57056a6` |
| Corrección TLS debug local | `328cb33` |
| `sesion-05-reto-3`: auditoría | `fe31715` |

Las ramas se conservan. Las pruebas de reglas y este cierre están en commits
posteriores. La sesión 5 todavía no se ha publicado en GitHub.

Para repetir la prueba de seguridad, con Node, Firebase CLI y Java 21 o superior:

```powershell
npm install --prefix test/firestore_rules
firebase emulators:exec --only firestore --project demo-wallet-audit "npm --prefix test/firestore_rules test"
```

El runner carga el archivo local `firestore.rules`. Comprueba creación y edición
válidas, rechazo de falsificación de createdBy, inmutabilidad de createdAt,
updatedAt del servidor, aislamiento, borrado lógico y migración de documento
anterior. Los mensajes PERMISSION_DENIED de los casos negativos son esperados;
el resultado final debe indicar **8/8 pruebas de reglas aprobadas**. Las ocho
pruebas no forman parte de las 206 que informa `flutter test`.

## Taller: movimientos en Cloud Firestore

### Reto 3: auditoría de escrituras

Rama `sesion-05-reto-3`. Los documentos nuevos contienen `createdAt`,
`updatedAt` (Timestamp del servidor) y `createdBy` (UID de la sesión).
Al editar o aplicar borrado lógico, la transacción conserva creación y autor
y actualiza `updatedAt`. La creación comprueba que el ID no exista antes de
escribir, para evitar sobrescribir un documento anterior. El mapper conserva
los campos de auditoría al convertir entidad y documento, incluyendo instantes
UTC leídos en la zona local del dispositivo.

Las reglas exigen `createdBy == request.auth.uid`, creación con
`createdAt == request.time` y `updatedAt == request.time`. En actualizaciones,
`createdAt` y `createdBy` deben conservar sus valores anteriores. Esto impide
atribuir operaciones a otra cuenta o reescribir la fecha de creación desde
un cliente, aunque se modifique la interfaz o se use directamente el SDK.
Las reglas fueron compiladas y publicadas en el proyecto del curso.

Compatibilidad: los registros de los retos anteriores se siguen leyendo sin
inventar metadatos. En su primera modificación el dueño añade autor y marcas
del servidor; esa creación marca el inicio de auditoría, no la fecha histórica
original del documento. Desde entonces son inmutables. El modo local conserva
los metadatos que reciba, pero no simula un servidor autenticado de Firebase.

`test/movement_audit_test.dart`: tres pruebas de tipos y round-trip de los
metadatos, conservación al copiar/editar y lectura de datos anteriores o
timestamps pendientes. Suite final: 206 pruebas aprobadas. Evidencias:
documento nuevo con los tres campos y documento editado con el mismo createdAt
y createdBy, pero updatedAt posterior: capturas confirmadas por el estudiante.
La comparación de reglas fue completada mediante ocho pruebas automatizadas
en Firestore Emulator; editar desde la consola de Datos usa privilegios
administrativos y no sirve como prueba de rechazo de un cliente.

### Reto 2: borrado lógico

Nota del entorno Android: se detectó inspección HTTPS de Avast. El emulador
no confiaba en la raíz usada por ese antivirus y Firestore fallaba con
`Trust anchor for certification path not found`. Para este equipo se preparó
un overlay opcional en `android/app/src/localDebug/`, ignorado por Git. Contiene
solo el certificado público de confianza de Windows y una configuración
`debug-overrides`; no se incorpora a release ni desactiva validación TLS.
Gradle usa ese overlay solo en debug y solo si existe. Se verificó la eliminación
real desde Android: el resumen pasó de 2 movimientos / S/ 300 a 1 / S/ 150.
En equipos sin inspección HTTPS ese overlay no es necesario.

Rama `sesion-05-reto-2`. `deletedAt` es Timestamp o null; si el campo falta
en un documento del taller, se trata como activo. `softDelete(id)` marca la
fecha y conserva ID, título, monto, tipo y fecha del movimiento. Repetir la
operación conserva la primera marca. El botón Eliminar y Vaciar historial
utilizan borrado lógico; no eliminan los documentos. El menú Papelera muestra
los registros marcados y su ID. Este reto permite reconstruir la papelera,
pero no incorpora todavía una acción de restauración.

`watchSummary`, `loadSummary` y `watchMonth` excluyen eliminados; `watchDeleted`
los recupera. Firestore filtra la marca en el adaptador después de recibir
los snapshots ordenados, para conservar los documentos antiguos sin deletedAt:
una consulta de igualdad a null excluiría campos ausentes. La consulta mensual
sigue restringiendo fechas en el servidor. Este enfoque descarga también las
marcas del rango; una colección grande requeriría migrar el campo y filtrar
activos en la consulta con su índice correspondiente.

Las reglas admiten deletedAt ausente, null o timestamp, manteniendo el dueño
y la validación de los demás campos. Los documentos nuevos incluyen null.
Tres pruebas nuevas verifican exclusión del resumen y del mes, reconstrucción
de papelera, ID y datos conservados, idempotencia, mapper y datos anteriores.
Suite: 203 aprobadas. Capturas confirmadas: billetera antes/después de eliminar,
papelera con el mismo ID y documento Firestore conservado con deletedAt.

### Reto 1: consulta por mes

Rama `sesion-05-reto-1`. `WalletRepository.watchMonth(DateTime month)`
emite resúmenes del intervalo [primer día del mes, primer día del siguiente).
Se usa el calendario local del parámetro o UTC si el parámetro es UTC; los
límites se convierten a Timestamp antes de consultar el servidor.
Firestore combina `date >= start`, `date < end` y `orderBy(date, descending: true)`.
Esta consulta necesita el índice de campo único descendente de `date`, creado
automáticamente por Firestore; no necesita un nuevo índice compuesto. El índice
tipo + fecha del taller sigue declarado para consultas que combinen esos campos.

En Billetera → Opciones del historial → Consultar mes se elige una fecha del
mes deseado. El diálogo escucha el repositorio inyectado; muestra el saldo del
mes y los movimientos en orden descendente, respetando la privacidad del monto.
Es una consulta independiente: no modifica el saldo global de la pantalla.

`flutter test test/month_query_test.dart`: tres pruebas cubren límites inclusivo
y exclusivo, orden, diciembre/enero, febrero bisiesto, UTC, mes vacío, cambios
reactivos y lista inmutable. La suite pasa de 197 a 200 pruebas.
Capturas del mes con datos y del mes vacío confirmadas por el estudiante.

Con Firebase Auth, cada sesión utiliza su propia colección
`users/{uid}/transactions/{txId}`. El identificador proviene del documento;
la ruta delimita la consulta y permite comparar el propietario con el UID
autenticado en el servidor. La colección real empieza vacía. El modo local
conserva los datos de demostración. Las secciones de S4 que siguen describen
el proyecto antes de agregar persistencia.

| Campo | Tipo y validación |
|---|---|
| title | string de 1 a 120 caracteres |
| category | string de hasta 60 caracteres |
| amount | número positivo |
| type | income o expense |
| date | Timestamp; el dominio utiliza DateTime |

Solo se aceptan estos cinco campos. El mapeador transforma los tipos sin que
el dominio importe Firebase. El Bloc escucha snapshots ordenados por fecha
descendente y conserva los filtros de presentación. El índice compuesto
en [firestore.indexes.json](firestore.indexes.json) prepara consultas por tipo
ascendente y fecha descendente. La caché local del SDK permite consultar
documentos ya descargados sin conexión; una lectura desde caché no confirma
que una escritura haya sido aceptada por el servidor.

| Operación | Dueño A o B | Otro usuario | Sin sesión |
|---|---|---|---|
| Leer o eliminar | Permitido | Denegado | Denegado |
| Crear o editar con datos válidos | Permitido | Denegado | Denegado |
| Escribir datos inválidos | Denegado | Denegado | Denegado |

**Estado D3:** modelo, repositorio, reglas locales, índice, lectura reactiva y
pruebas implementados. Resultado local: 197 pruebas (192 anteriores + 5).
El 6 de diciembre de 2026, Firebase confirmó el despliegue de las reglas y del
índice en la base Standard `(default)` de `wallet-unsaac-a72ed` (ubicación
`nam5`). Evidencia del taller: movimiento de S/ 150 registrado desde Android; el simulador permitió al dueño leerlo y rechazó la lectura autenticada de otro usuario.
No confundir una billetera vacía de B con una denegación de lectura sobre A.

Para publicar en la base predeterminada del proyecto del curso, con acceso
autorizado y la base creada: `firebase deploy --only "firestore:rules,firestore:indexes" --project wallet-unsaac-a72ed`.
En el simulador de reglas, realizar un get sobre el mismo documento de A
primero con el UID de A y luego con el UID de B; conservar ambas decisiones.
Repetir intercambiando los usuarios. Para reproducir la suite local:
`flutter test test/movement_firestore_mapper_test.dart` y `flutter test`.

## Taller S4: navegación protegida y D2

La rama `sesion-04` incorpora `go_router: ^18.1.3` (resuelto 18.1.3).
Entorno comprobado: Flutter 3.47.5 y Dart 3.13.4; se conserva el SDK instalado,
compatible con la dependencia del curso. Base S3: 177 pruebas. Taller S4: 182
pruebas, incluidas las cinco de `test/navigation_test.dart`.

**Cierre S4:** taller y tres retos integrados localmente en `sesion-04`.
Validación final: analyze sin observaciones, 192 pruebas aprobadas y APK debug
compilado e instalado. El estudiante confirmó las capturas del taller, de la
verificación manual y de los tres retos. La app quedó en modo Firebase normal,
sin el temporizador local de expiración. La sesión 4 y sus tres ramas de retos
se publicaron en GitHub el 2 de diciembre de 2026.

Informe editable: [Informe_Sesion04_UNSAAC.docx](docs/Informe_Sesion04_UNSAAC.docx),
con la estructura del modelo de S2 y 22 espacios para capturas. Completar datos
personales e insertar las imágenes antes de exportar a PDF.

| Ruta | Nombre | Propósito |
| --- | --- | --- |
| `/splash` | `splash` | Esperar la resolución inicial de la sesión. |
| `/login` | `login` | Acceso y recuperación de contraseña. |
| `/register` | `register` | Registro. |
| `/home` | `home` | Billetera; primera rama del shell. |
| `/profile` | `profile` | Identidad, edición y logout; segunda rama. |
| `/movement/:id` | `movement` | Detalle buscado por id en MovementsBloc. |
| `/settings` | `settings` | Ajustes; tercera rama del shell (reto 3). |
| `/settings/:section` | `settingsSection` | Apariencia o privacidad (reto 3). |
| Cualquier ruta desconocida | — | Página de error con salida segura. |

Las rutas y nombres se centralizan en `lib/core/router/app_routes.dart`.
`AppRouter` sustituye a `AuthGate`: `redirect` consulta AuthBloc, sin llamadas
Firebase ni mensajes dentro del guardián. `AuthInitial` espera en splash;
`AuthLoading` conserva la ubicación para no desmontar formularios. La tabla
describe estados resueltos:

| Estado | Login | Registro | Home | Perfil | Detalle | Ajustes y sección | Ruta inválida |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Sin sesión | Permitido | Permitido | Login | Login | Login | Login | Error |
| Con sesión | Home | Home | Permitido | Permitido | Permitido | Permitido | Error |
| Pérdida de sesión | Login desde ruta privada | Permitido después de resolver la pérdida | Login | Login | Login | Login | Error |

La pérdida de sesión saca al usuario de las páginas privadas; posteriormente
puede acceder al registro como cualquier usuario sin sesión. Los mensajes de
expiración y cierre voluntario de S3 se conservan en un listener separado.
Los diálogos privados se cierran al perder la sesión. Las restricciones de rutas
son de interfaz: la autorización de datos debe aplicarse también en el backend.

`GoRouterRefreshStream` adapta el stream de AuthBloc a `ChangeNotifier` y cancela
su suscripción en `dispose`. El router se crea una vez en el State de la raíz,
debajo de los providers, y se libera junto con el adaptador. Cambiar el tema no
recrea el router. `StatefulShellRoute.indexedStack` y `goBranch` conservan el
estado de las ramas (dos en el taller, tres después del reto 3). El detalle respeta la privacidad del monto y diferencia
entre carga, fallo y movimiento inexistente.

- `go` / `goNamed`: establece la ubicación declarativa; se usa para cambiar destino.
- `pushNamed`: apila el registro o detalle para volver a la pantalla anterior.
- `pop`: vuelve en la pila; si no existe, registro y detalle ofrecen una ruta de salida.

Las cinco pruebas verifican: guardián sin sesión (tres rutas privadas), guardián
con sesión (login y registro, cambio de pestañas y tema sin recrear router),
logout desde perfil sin retorno al shell, parámetro de detalle con salida y
id inexistente, y página de error con/sin sesión.

```powershell
git switch sesion-04
flutter analyze
flutter test test/navigation_test.dart
flutter test
flutter run -d emulator-5554
```

Lista D2 del taller:

- [x] Autenticación S3 integrada y rutas nombradas protegidas.
- [x] `refreshListenable`, router estable y shell con dos ramas.
- [x] Detalle parametrizado, estado inexistente y página de error.
- [x] Cinco pruebas de navegación y regresiones S3 conservadas.
- [x] Tabla de rutas, matriz y decisiones documentadas.
- [x] Verificación manual S4 y capturas confirmadas por el estudiante.
- [x] Tres retos integrados, conservando sus ramas independientes.
- [x] Suite completa de 192 pruebas y analyze sin observaciones.
- [ ] Revisión entre pares y defensa personal del código.

Capturas confirmadas: billetera con barra inferior, perfil, detalle de `tx-001`,
salidas de analyze/pruebas, reapertura con sesión, cierre, enlace externo con y
sin sesión, expiración local, cierre voluntario y ajustes. Los casos de ruta
inexistente y sección inválida están comprobados por tests; sus capturas
manuales opcionales no se dan por realizadas. Las imágenes las conserva el
estudiante y no se han añadido al repositorio.

| Rama S4 | Contenido | Commit de la etapa |
| --- | --- | --- |
| `sesion-04` | Taller y tres retos integrados, más documentación de cierre. | Ver HEAD. |
| `sesion-04-reto-1` | Enlaces externos y protección en arranque frío. | `9952852` |
| `sesion-04-reto-2` | Expiración desde perfil y cierre voluntario. | `1d9b6e1` |
| `sesion-04-reto-3` | Ajustes parametrizados y tres ramas. | `430b432` |

El taller está en `53d8e82`, con restricción de dependencia alineada en `6bef746`.
La integración se hizo por fast-forward, sin reescribir historial ni borrar ramas.
Pruebas por etapa: base 177 → taller 182 → reto 1 187 → reto 2 190 → reto 3 192.

Referencias S4: guía de aplicación de la sesión 4 IF616BIN;
[GoRouter](https://pub.dev/documentation/go_router/18.1.3/go_router/GoRouter-class.html)
y [StatefulShellRoute](https://pub.dev/documentation/go_router/18.1.3/go_router/StatefulShellRoute-class.html).

## S4 — Reto 1: enlace externo a un movimiento

Rama: `sesion-04-reto-1`. Android registra el esquema `wallet`, host `unsaac`
y prefijo `/movement/` en el manifiesto. Flutter entrega el enlace a GoRouter
sin añadir plugins. URL de prueba: `wallet://unsaac/movement/tx-001`.
Este esquema cumple la alternativa de la guía; no requiere dominio HTTPS ni
`assetlinks.json`. La configuración nativa de este reto se limita a Android.

- Con sesión, el enlace abre el detalle de `tx-001`.
- Sin sesión, el guardián redirige al login y no muestra información privada.
- En arranque frío, splash espera al stream de autenticación y conserva solo
  la ruta interna solicitada. Con sesión restaurada continúa al detalle;
  sin sesión descarta ese destino. Después de acceder se abre la billetera:
  se puede volver a enviar el enlace para abrir el detalle.
- Las operaciones de formulario posteriores mantienen la regla de conservar
  la pantalla durante `AuthLoading`.

Pruebas: `flutter test test/deep_link_test.dart` (5): envío con/sin sesión,
arranque frío con/sin sesión y restauración demorada sin construir el detalle.
El taller mantiene sus cinco pruebas de navegación; suite total: 187 pruebas.

Para la comprobación externa en el emulador, después de instalar esta versión,
ejecutar en PowerShell (sin necesidad de que `adb` esté en PATH):

```powershell
& "$env:LOCALAPPDATA/Android/sdk/platform-tools/adb.exe" -s emulator-5554 shell am start -W -a android.intent.action.VIEW -c android.intent.category.BROWSABLE -d "wallet://unsaac/movement/tx-001"
```

Repetir con sesión iniciada y después de cerrar sesión. Para verificar también
arranque frío, cerrar el proceso sin borrar sus datos antes de reenviar el enlace:

```powershell
& "$env:LOCALAPPDATA/Android/sdk/platform-tools/adb.exe" -s emulator-5554 shell am force-stop pe.edu.unsaac.wallet_unsaac
```

Evidencias a capturar: comando externo y detalle con `tx-001`; mismo comando
sin sesión y pantalla de login. Pruebas automatizadas en verde no sustituyen
esas capturas manuales. Estado: capturas del reto 1 confirmadas por el
estudiante. La verificación manual del taller (persistencia, pestañas, detalle,
cierre y retorno al registro) fue confirmada por el estudiante antes del reto 1.

Referencia: [Deep linking en Flutter](https://docs.flutter.dev/ui/navigation/deep-linking).

## S4 — Reto 2: expiración de sesión desde Perfil

Rama: `sesion-04-reto-2`, creada sobre el reto 1. Se reutilizan el motivo de
cierre modelado en S3, el listener global y el guardián de S4. No hace falta
duplicar lógica de autenticación ni añadir navegación manual al perfil.

`FakeAuthRepository.changeUser(null)` simula la emisión del stream mientras
el usuario está en `/profile`. AuthBloc emite `AuthUnauthenticated` con motivo
`expired`; `refreshListenable` activa el guardián, que redirige a `/login`.
El listener muestra «Tu sesión expiró. Vuelve a iniciar sesión.». Un logout
solicitado muestra «Cerraste sesión.», con motivo `signedOut`. No se confunden
ambos casos. Si está abierto el diálogo de edición, se cierra al perder acceso.

Pruebas nuevas: `flutter test test/session_navigation_test.dart` (3): expiración
desde perfil con bloqueo de regreso y aviso único, cierre voluntario desde
perfil y expiración durante la edición. Suite completa: 190 pruebas.

Para reproducirlo manualmente, detener la ejecución anterior y ejecutar:

```powershell
flutter run -d emulator-5554 --dart-define=SIMULAR_EXPIRACION=true
```

Este modo usa el repositorio **local**, no Firebase: acceder con
`estudiante@unsaac.edu.pe` / `wallet123`, abrir Perfil y esperar 15 segundos
desde el login. El temporizador emite null sin invocar signOut. Capturar Perfil
antes de la pérdida y luego el login con el mensaje de expiración. Volver a
acceder y pulsar Cerrar sesión desde Perfil antes de 15 segundos para capturar
el mensaje de cierre voluntario. Capturas de este reto confirmadas por el estudiante.

Los tokens de Firebase no se guardan en estados BLoC, SharedPreferences ni
archivos de la app: el SDK administra su persistencia y renovación. Así se
evitan copias adicionales de credenciales y lógica paralela de refresco.
La simulación representa pérdida de sesión observada en el stream; la caducidad
de un ID token por sí sola no implica logout, pues el SDK puede renovarlo.
El repositorio local académico no emite tokens de Firebase.

Referencia: [estado y persistencia de Firebase Auth para Flutter](https://firebase.google.com/docs/auth/flutter/start).

Para volver a Firebase, detener el proceso y ejecutar `flutter run -d emulator-5554`
sin el flag. Hot reload no cambia los valores de `--dart-define`.

## S4 — Reto 3: ajustes con parámetro y tres ramas

Rama: `sesion-04-reto-3`, sobre el reto 2. Se agrega la tercera rama privada
de `StatefulShellRoute.indexedStack` y un destino Ajustes en la barra inferior.

| Ruta | Nombre | Parámetro |
| --- | --- | --- |
| `/settings` | `settings` | Índice de ajustes. |
| `/settings/:section` | `settingsSection` | `appearance` o `privacy`. |

El índice navega con `goNamed` y `pathParameters`. La subruta lee `section`
desde `GoRouterState`. `SettingsSection.parse` valida una lista cerrada de
secciones. Una sección desconocida muestra «Sección no válida», conserva la
barra inferior y ofrece «Volver a ajustes», sin mostrar controles de otra sección.
El guardián protege tanto `/settings` como sus subrutas: sin sesión redirigen
al login, también cuando el parámetro es inválido. Con sesión muestran el
contenido o el estado de sección inválida según corresponda.

Apariencia permite elegir Claro, Oscuro o Sistema mediante ThemeCubit;
la preferencia de tema se conserva como antes. Privacidad permite ocultar
montos mediante PrivacyCubit; su estado es de la ejecución actual, no persistente.
La pantalla de detalle y la billetera respetan esa preferencia.

Las dos pruebas de `test/settings_navigation_test.dart` comprueban navegación,
lectura del parámetro, cambio de tema sin recrear router, filtro de billetera,
identidad de las páginas de las tres ramas, regreso a la subruta de ajustes,
conservación del interruptor y parámetro inválido con salida y protección de sesión.
Suite completa: 192 pruebas (177 base + 5 taller + 5 reto 1 + 3 reto 2 + 2 reto 3).

Verificación y capturas confirmadas por el estudiante:

1. Barra inferior con Billetera, Perfil y Ajustes.
2. Ajustes → Apariencia; seleccionar Oscuro y cambiar entre las tres pestañas.
   Al regresar a Ajustes debe seguir en Apariencia con Oscuro seleccionado.
3. Volver al índice → Privacidad; activar Ocultar montos y comprobar Billetera.
4. Resultado de `flutter test test/settings_navigation_test.dart` y suite completa.

Si se desea visualizar el parámetro inválido en Android con sesión, el siguiente
comando diagnóstico dirige explícitamente el intent a la actividad (el filtro
público del reto 1 sigue limitado a movimientos):

```powershell
& "$env:LOCALAPPDATA/Android/sdk/platform-tools/adb.exe" -s emulator-5554 shell am start -W -a android.intent.action.VIEW -n pe.edu.unsaac.wallet_unsaac/.MainActivity -d "wallet://unsaac/settings/no-existe"
```

El caso inválido está validado automáticamente; su captura manual es opcional.
El reto se ejecuta normalmente sin `SIMULAR_EXPIRACION`, para poder comprobar
las pestañas sin temporizador. Las evidencias del último reto están confirmadas;
la revisión entre pares y la defensa personal del código siguen pendientes.

## Base conservada: sesión 3

Aplicación de finanzas personales de **Desarrollo de Software II (IF616BIN)**,
UNSAAC. La sesión 3 parte de la sesión 2 con sus cuatro retos y agrega
el taller guiado de autenticación con Firebase y BLoC, recuperación de contraseña
y edición del nombre de perfil, además de mensajes de cierre y expiración de sesión.

Los movimientos se almacenan **en memoria** y se restablecen al reiniciar el
proceso. La autenticación usa Firebase en Android cuando se inicializa
correctamente; existe un modo local de demostración. No se utiliza Firestore.
Se conservan el tema, la privacidad y la paleta de la sesión 1.

## Ejecutar

Requisitos: Flutter estable con Dart compatible con `^3.12.2`, Android Studio,
SDK Android, emulador o dispositivo con depuración USB y Git.

Desde una copia que contenga la rama de la sesión 3, configura Firebase como se
indica abajo y ejecuta:

```powershell
git switch sesion-03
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

## Taller guiado de la sesión 3: autenticación

### Configurar Email/Password

1. Abre [Firebase Console](https://console.firebase.google.com/project/wallet-unsaac-a72ed/authentication/providers)
   y comprueba el proyecto `wallet-unsaac-a72ed`.
2. En Authentication → Sign-in method, habilita **Email/Password** y guarda.
   El acceso mediante enlace de correo no es necesario.
3. Comprueba la app Android con applicationId `pe.edu.unsaac.wallet_unsaac`.
   Este flujo no requiere SHA-1. INTERNET está en el manifiesto principal.
4. Ejecuta `flutter pub get` y vuelve a compilar: se agregó un plugin nativo.
5. Registra una cuenta de prueba desde la app y confirma su aparición en
   Authentication → Users. No incluyas la contraseña en capturas ni commits.

La dependencia declarada es `firebase_auth: ^7.0.1`, como indica la guía;
el archivo de bloqueo resuelve la versión compatible **7.1.0**.
La tarjeta **Firebase: conectado** confirma Firebase Core; no confirma que
Email/Password esté habilitado. El proveedor y la persistencia real requieren
comprobación manual; no se deducen de las pruebas con repositorios falsos.

### Modo local

Si Firebase no está disponible se utiliza `InMemoryAuthRepository`. También se
puede elegir expresamente en un Android configurado:

```powershell
flutter run -d emulator-5554 --dart-define=AUTH_LOCAL=true
```

Cuenta pública de demostración: **estudiante@unsaac.edu.pe / wallet123**.
El aviso del formulario identifica este modo. Permite registro, acceso y cierre;
normaliza el correo al quitar espacios exteriores y convertirlo a minúsculas.
Las cuentas y sus contraseñas solo viven en memoria como ejercicio académico.
No es autenticación de producción ni conserva la sesión al reiniciar el proceso.

Con Firebase se usa `authStateChanges()` como fuente de la sesión. El SDK
conserva y restaura la sesión; la app no copia usuarios, contraseñas ni tokens a
SharedPreferences. Para probar persistencia, cierra completamente la app y vuelve
a abrirla sin borrar sus datos y sin usar `AUTH_LOCAL=true`.

### Arquitectura y comportamiento

- [AuthUser](lib/features/auth/domain/entities/auth_user.dart),
  [AuthException y mensajes](lib/features/auth/domain/failures/auth_failure.dart) y
  [AuthRepository](lib/features/auth/domain/repositories/auth_repository.dart)
  forman el dominio y no importan Firebase ni Flutter.
- [FirebaseAuthRepository](lib/features/auth/data/repositories/firebase_auth_repository.dart)
  traduce al usuario del SDK y sus excepciones; comprueba el usuario no nulo
  al acceder y registrar.
- [AuthBloc](lib/features/auth/presentation/blocs/auth/auth_bloc.dart) observa el
  stream mediante `emit.forEach`. Procesa `AuthStarted`, `AuthLoginRequested`,
  `AuthRegisterRequested` y `AuthLogoutRequested`. Impide operaciones simultáneas
  y suscripciones duplicadas. Los eventos ocultan credenciales en `toString`.
- Los estados sellados `Initial`, `Loading`, `Authenticated` y `Unauthenticated`
  comparan por valor. No guardan contraseñas. Un cierre fallido conserva el
  usuario y adjunta un mensaje.
- En S3, `AuthGate` elegía acceso o billetera. En S4 fue reemplazado por
  [AppRouter](lib/core/router/app_router.dart), debajo de los providers.
  El guardián conserva la ruta durante `Loading`; el listener de la raíz
  muestra los mensajes sin tomar decisiones de acceso.
- Acceso y registro comparten validadores, campos y marco visual. Validan correo,
  contraseña de al menos seis caracteres y confirmación en el registro. Bloquean
  el envío mientras esperan. Un registro correcto cierra su ruta provisional.
- La billetera muestra el correo y solicita confirmación antes de cerrar sesión.
  El Bloc de movimientos se crea al entrar en ella para que su listener pueda
  recibir también los errores de la carga inicial.

### Errores y mensajes

| Código Firebase | Mensaje visible |
|---|---|
| `invalid-email` | El correo no tiene un formato válido. |
| `user-not-found`, `wrong-password`, `invalid-credential` | Correo o contraseña incorrectos. |
| `user-disabled` | Esta cuenta está deshabilitada. Contacta al administrador. |
| `email-already-in-use` | Ya existe una cuenta con ese correo. |
| `weak-password` | La contraseña es demasiado débil. Usa al menos 6 caracteres. |
| `operation-not-allowed` | El acceso con correo y contraseña no está habilitado en Firebase. |
| `too-many-requests` | Demasiados intentos. Espera unos minutos y vuelve a intentarlo. |
| `network-request-failed` | No se pudo conectar. Revisa tu conexión a Internet. |
| Otro código | Ocurrió un error inesperado. Inténtalo de nuevo. |

Los códigos se comparan sin prefijo `auth/`. El error de acceso es genérico para
no revelar si una cuenta existe. No se muestra el texto interno del SDK.

### Pruebas del taller

El punto de partida pasó **80 pruebas**, frente a las 27 de la guía de referencia,
porque incluye los retos y las pruebas adicionales de la sesión 2.
Resultado del taller registrado el **30/11/2026**: análisis sin observaciones y
**124 pruebas aprobadas**, incluidas las 44 nuevas siguientes:

`flutter build apk --debug` también finalizó correctamente. La aplicación se
instaló y abrió en el emulador Android `emulator-5554` en modo Firebase.

| Archivo | Casos | Comportamiento |
|---|---:|---|
| [auth_bloc_test.dart](test/auth_bloc_test.dart) | 13 | Estado inicial, igualdad, sesión restaurada, acceso, registro, errores, cierre fallido, stream, concurrencia y cancelación. |
| [auth_widget_test.dart](test/auth_widget_test.dart) | 10 | Validación, acceso, carga conservando campos, errores, registro y confirmación/cancelación de cierre. |
| [auth_validators_test.dart](test/auth_validators_test.dart) | 5 | Correo, mínimo de contraseña y confirmación. |
| [auth_error_mapper_test.dart](test/auth_error_mapper_test.dart) | 11 | Traducción de códigos sin filtrar detalles internos. |
| [in_memory_auth_repository_test.dart](test/in_memory_auth_repository_test.dart) | 5 | Stream, normalización, identidad, errores y ausencia de persistencia local. |

Las pruebas nuevas no inicializan Firebase ni necesitan red. Las pruebas
anteriores que construyen `WalletApp` inyectan una sesión autenticada falsa.
El fake que emite un usuario al iniciar comprueba la restauración del estado en
el Bloc; no sustituye la prueba manual de persistencia del SDK en Android.

### D2 parcial y evidencias pendientes

- [x] Rama `sesion-03` creada desde `main` actualizado localmente con la sesión 2.
- [x] Dependencia instalada, entidades, repositorios, mapper y AuthBloc implementados.
- [x] Gate, formularios y cierre con confirmación implementados.
- [x] Análisis sin observaciones y 124 pruebas aprobadas.
- [x] README con configuración, modo local y mensajes.
- [x] Confirmar Email/Password habilitado en Console y guardar captura.
- [x] Comprobar registro, acceso y cierre en el emulador con Firebase real.
- [x] Comprobar sesión persistente al cerrar y abrir el proceso.
- [x] Guardar capturas del análisis, suite de pruebas y pantallas del taller.
- [x] Taller y tres retos guardados en commits e integrados en `sesion-03`.
- [ ] Completar la revisión y explicación personal del estudiante.
- [ ] Actualizar el remoto de GitHub.

Capturas del taller: rama actual; proveedor habilitado; login; validación de
campos; registro; billetera con correo; error de acceso; confirmación de cierre y
regreso al login. En la etapa de verificación se registrarán también el usuario
en Firebase, la reapertura con sesión y los resultados de los comandos.
Verificación manual realizada por el estudiante y confirmada en la conversación:
proveedor habilitado (captura compartida), registro con usuario visible en Firebase,
reapertura de la app conservando sesión, cierre con retorno al login, rechazo de
contraseña incorrecta y acceso posterior correcto. El estudiante confirmó la
toma de las capturas. GoRouter y sus guardas corresponden a la sesión 4.

## Reto 1: recuperación de contraseña

Desde el login, **¿Olvidaste tu contraseña?** abre un diálogo con el correo
precargado. Solo valida el correo; no exige recordar la contraseña. Cancelar no
envía solicitudes. El formulario envía `AuthPasswordResetRequested` y el Bloc
invoca `AuthRepository.sendPasswordResetEmail(String email)`. Mientras espera,
bloquea nuevas solicitudes y mantiene el login.

Firebase envía el enlace con su SDK; si responde `user-not-found`, el repositorio
devuelve el mismo resultado que ante un envío correcto. La confirmación es:
**«Si existe una cuenta con ese correo, recibirás un enlace para restablecer tu
contraseña.»** No se consulta previamente si existe una cuenta. Los fallos de red,
demasiados intentos y otros problemas utilizan los mensajes estables existentes.
La implementación local valida el formato y simula la solicitud sin enviar
correos ni modificar cuentas, contraseñas o sesión.

[auth_password_reset_test.dart](test/auth_password_reset_test.dart) añade 15 casos:
cinco del Bloc (éxito, error de red, error inesperado, sesión autenticada y
concurrencia), tres del repositorio local, tres del adaptador Firebase con SDK
falso y cuatro de interfaz. Ninguno inicializa Firebase ni utiliza red.

Resultado del reto 1: `flutter analyze` sin observaciones, **139 pruebas
aprobadas** (124 anteriores y 15 nuevas), APK de depuración compilada y app
actualizada en el emulador. La recepción del correo queda pendiente de la
comprobación manual del estudiante.

Evidencias del reto: enlace en el login, diálogo de recuperación, validación de
correo inválido, confirmación genérica y terminal con análisis y pruebas.
La recepción real del correo y el cambio de contraseña mediante el enlace se
comprueban manualmente con una cuenta de prueba cuyo buzón sea accesible.
No se deben incluir enlaces de recuperación en capturas porque permiten cambiar
la contraseña. El estudiante confirmó que terminó las capturas del reto 1;
no confirmó todavía la recepción del correo.

## Reto 2: perfil con nombre para mostrar

En la billetera, abre el menú de tres puntos y elige **Editar perfil**. El diálogo
precarga el nombre actual y envía `AuthDisplayNameUpdateRequested`. El Bloc llama
a `AuthRepository.updateDisplayName(String name)`; las implementaciones devuelven
un `AuthUser` nuevo con el mismo UID y correo. `copyWith` no permite editar la
identidad. El nombre y su inicial aparecen en la barra de la billetera; antes de
definir un nombre se muestran el correo y su inicial.

Un nombre vacío o compuesto solo por espacios **se rechaza**, tanto en el
formulario como en los repositorios. Se muestra «Ingresa un nombre para mostrar.»
y se conserva el perfil anterior. Los espacios exteriores se eliminan. Cancelar
no envía cambios. Durante la escritura se muestra progreso y se bloquean los
botones; si falla, se conserva la sesión y el diálogo permite reintentar.

`AuthAuthenticated.isUpdatingProfile` forma parte de la igualdad por valor.
El Bloc publica explícitamente el usuario devuelto por Firebase porque un cambio
de nombre no garantiza un evento de `authStateChanges()`. La implementación local
actualiza el registro de la cuenta y emite el nuevo usuario por su stream. El nombre
se conserva al salir y acceder de nuevo mientras viva ese repositorio en memoria.
Con Firebase queda guardado en el perfil remoto y se recupera al reiniciar la app.

[auth_profile_test.dart](test/auth_profile_test.dart) añade **19 pruebas sin red**:
una de igualdad e inmutabilidad, siete del Bloc, tres del repositorio local,
tres del adaptador Firebase con SDK falso y cinco de widgets. Comprueban cambio
por valor, UID y correo conservados, validación, guardado, errores, cancelación,
reintento, concurrencia y nombre precargado.

Resultado: análisis sin observaciones y **158 pruebas aprobadas** (139 anteriores
y 19 nuevas). El estudiante confirmó que terminó las capturas de este reto:
diálogo, nombre e inicial en la barra, validación de nombre vacío y terminal.
El UID se compara con el de la cuenta registrada en Console.

## Reto 3: mensajes de sesión y expiración

Los dos estados de sesión conservan su mensaje opcional. Además,
`AuthUnauthenticated.sessionEndReason` distingue `signedOut` de `expired` y forma
parte de la igualdad por valor. El Bloc conserva la identidad observada y marca
cuándo se solicitó un cierre voluntario antes de llamar al repositorio:

| Situación | Resultado visible |
|---|---|
| Sin sesión al arrancar | Login sin mensaje de expiración. |
| Cierre solicitado que finaliza correctamente | Login y «Cerraste sesión.». |
| El stream pasa de usuario a `null` sin cierre solicitado | Login y «Tu sesión expiró. Vuelve a iniciar sesión.». |
| Falla el cierre y la sesión sigue disponible | Billetera y «No se pudo cerrar sesión.» seguido del motivo. |
| Falla el cierre después de que el stream perdió al usuario | Login con aviso de expiración; no se restaura una identidad inválida. |
| Error de conexión del stream sin pérdida del usuario | Se conserva la billetera y se informa del error. |

El SnackBar de expiración ofrece **Volver a iniciar sesión** y permanece 20
segundos para poder leerlo. La acción deja visible el login y limpia el aviso;
no inicia sesión automáticamente. Eventos `null` repetidos no duplican el aviso.
Si había un diálogo de perfil abierto, se cierra al perder la sesión.

### Por qué la app no guarda el token

Firebase administra los tokens, su renovación y la persistencia de la sesión.
Copiarlos a SharedPreferences, estados de BLoC o archivos crearía una segunda
fuente de verdad, con riesgo de usar credenciales vencidas o exponerlas. La app
conserva únicamente `AuthUser` (UID, correo y nombre); SharedPreferences se usa
para las preferencias visuales. No se inspecciona ni se registra el token.

El vencimiento de un ID token no implica por sí solo cerrar la sesión, porque el
SDK puede renovarlo. Este reto interpreta como expiración la pérdida inesperada
de la sesión notificada por el repositorio. Deshabilitar o eliminar una cuenta
desde Console no garantiza un evento inmediato: Firebase documenta que hace
falta una recarga explícita para detectar esas acciones administrativas. No se
implementa sondeo periódico ni revocación remota en esta guía.
Referencia: [estado y persistencia de Firebase Auth](https://firebase.google.com/docs/auth/flutter/start).

### Demostración para las capturas

Para reproducir expiración de forma controlada, ejecuta:

```powershell
flutter run -d emulator-5554 --dart-define=SIMULAR_EXPIRACION=true
```

Esta opción selecciona expresamente el repositorio **local** y finaliza cada
sesión a los **15 segundos** de acceder o registrarse. Entra con la cuenta
`estudiante@unsaac.edu.pe / wallet123`, espera y captura el login con el aviso y
su acción. La contraseña y el nombre de la cuenta real de Firebase no se cambian.
El temporizador es solo una demostración; la ejecución normal no tiene ese límite.

Para observar el cierre fallido, en otra ejecución:

```powershell
flutter run -d emulator-5554 --dart-define=SIMULAR_ERROR_CIERRE=true
```

También utiliza el repositorio local. El primer intento de cerrar sesión falla y
mantiene la billetera; el segundo funciona y muestra «Cerraste sesión.». Ambas
opciones se pueden combinar. Para volver a Firebase real, detén la ejecución e
inicia `flutter run -d emulator-5554` sin estas opciones. No basta con hot reload
para cambiar los valores de `--dart-define`.

[auth_session_test.dart](test/auth_session_test.dart) incorpora **19 pruebas**:
11 del motivo y flujo del Bloc, cinco de widgets y tres del modo local. Incluyen
expiración, cierre voluntario, cierre fallido, evento tardío, duplicados, pérdida
de sesión durante el cierre, nueva autenticación y cierre del diálogo de perfil.
Son pruebas sin Firebase ni red. Suite completa: **177 pruebas aprobadas** y
análisis sin observaciones. El estudiante confirmó la toma de capturas de
expiración, regreso al login, cierre fallido y cierre voluntario. Las dos primeras
comprobaciones se realizaron con `SIMULAR_EXPIRACION=true`; las de cierre, con
`SIMULAR_ERROR_CIERRE=true`. Son demostraciones locales y no una revocación real
de tokens de Firebase.

### Cierre de la sesión 3

| Parte | Pruebas acumuladas | Evidencias confirmadas por el estudiante |
|---|---:|---|
| Base de sesión 2 | 80 | Punto de partida sin errores. |
| Taller y verificación | 124 | Formularios, validaciones, Console, usuario registrado, persistencia, acceso y cierre. |
| Reto 1 | 139 | Recuperación y confirmación genérica. Recepción del correo aún no confirmada. |
| Reto 2 | 158 | Edición, nombre e inicial, validación y terminal. |
| Reto 3 | 177 | Expiración simulada, regreso al login, cierre fallido y cierre voluntario. |

El análisis estático y la suite de 177 pruebas finalizaron correctamente. El
informe debe distinguir los flujos comprobados con Firebase real de los casos
controlados del modo local. Las capturas están en poder del estudiante y no se
han agregado al repositorio. Quedan la revisión personal, el informe y la subida
a GitHub. GoRouter y las pruebas de navegación completarán D2 en la sesión 4.

## Ramas de la sesión 3

| Rama | Avance conservado |
|---|---|
| `sesion-03` | Taller y tres retos integrados. |
| `sesion-03-reto-1` | Recuperación de contraseña, encima del taller. |
| `sesion-03-reto-2` | Perfil con nombre, encima del reto 1. |
| `sesion-03-reto-3` | Mensajes y expiración de sesión, encima del reto 2. |

Cada reto conserva su commit en su rama. El taller está en el commit `85a2acc`;
los retos 1, 2 y 3, en `a24903b`, `30cb3c2` y `cd29555`, respectivamente.
Se integraron mediante fast-forward en `sesion-03`, sin reescribir el historial.
Las ramas `reto-1` a `reto-4` corresponden a la sesión 2 y conservan sus commits.
La subida a GitHub queda pendiente de la indicación del estudiante.

Para capturar las ramas y sus commits:

```powershell
git branch --list "sesion-03*"
git log --oneline --decorate -5
```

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
coordina eventos, estados e interfaz. La funcionalidad `auth` sigue la misma regla.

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

El informe de la sesión 3 se preparará a partir de las evidencias tomadas al
terminar cada etapa: taller, verificación y cada reto. No se marcarán como
comprobados los pasos de Firebase que aún no se hayan ejecutado.

Material principal: guías de aplicación de las sesiones 2 y 3 del curso IF616BIN.
Referencias técnicas: [Flutter](https://docs.flutter.dev/),
[BLoC](https://bloclibrary.dev/),
[Firebase para Flutter](https://firebase.google.com/docs/flutter/setup),
[acceso con contraseña](https://firebase.google.com/docs/auth/flutter/password-auth)
y [sesión con Firebase Auth](https://firebase.google.com/docs/auth/flutter/start).

Declaración de uso de IA: se utilizó Codex para leer y contrastar la guía,
implementar código, generar y ejecutar pruebas y actualizar la documentación.
La revisión personal del estudiante y la explicación de las decisiones deben
completarse antes de presentar el informe; esta declaración no afirma que esa
revisión ya se haya realizado.
