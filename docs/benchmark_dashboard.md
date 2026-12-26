# Sesión 9 · Reto 2: benchmark del cálculo del Panel

Rama: `sesion-09-reto-2`. Se mide el [calculador real](../lib/features/dashboard/domain/entities/dashboard_data.dart)
con el [ejecutable de benchmark](../tool/benchmark_dashboard.dart), sin cambiar
el algoritmo del Panel ni usar Firebase o datos personales.

## Comandos reproducibles

Desde la raíz del proyecto, en PowerShell:

```powershell
New-Item -ItemType Directory -Force build/benchmarks | Out-Null
dart compile exe tool/benchmark_dashboard.dart -o build/benchmarks/dashboard_benchmark.exe
& ./build/benchmarks/dashboard_benchmark.exe
```

El binario AOT se genera en build, ignorado por Git. No se redirige la salida
a archivos .log. Alternativamente `dart run tool/benchmark_dashboard.dart`
ejecuta el mismo programa con JIT: **no comparar sus cifras con AOT como si
fueran el mismo modo**. La ejecución registrada a continuación es AOT Windows.

## Metodología

- Dart 3.13.4, Windows x64, 20 procesadores lógicos reportados por Platform.
- Dos cargas: **1000 y 10000 movimientos** sintéticos, importes enteros positivos,
  tipos alternados, 24 categorías, 12 meses y 365 días en 2026.
- IDs únicos y fechas en orden no cronológico, determinadas por `(i * 37) % 365`.
- El conjunto se crea una vez por tamaño, fuera del cronómetro, con lista
  inmutable. Sin filtro: todos los movimientos están activos. No se carga la red.
- Se ejecuta DashboardCalculator.build completo, incluida agregación diaria de
  S8, categorías, meses, ordenación y construcción del resultado inmutable.
- Se verifica un resultado de referencia; después, **20 calentamientos por modo
  y tamaño** y **40 muestras por modo y tamaño**. Se alterna qué modo se mide
  primero en cada pareja. No se elimina ninguna muestra por ser lenta.
- Stopwatch mide microsegundos y se presenta en milisegundos: mediana, p95 por
  rango más cercano y media aritmética. No hay umbral de tiempo que haga fallar
  una máquina más lenta.
- La vía directa mide el cálculo; Isolate.run mide la latencia completa: arranque,
  transferencia del resumen, cálculo y devolución. No representa un pool persistente.
- Después de detener el cronómetro se verifican totales conocidos, cardinalidades,
  cierre diario y equivalencia de todas las series. Si difieren, se lanza error;
  no se acepta un resultado rápido incorrecto. Estos controles no se suman a la
  suite Flutter como pruebas nuevas.

El patrón de importes permite comprobar ingresos `n/100 * 2500`, egresos
`n/100 * 2550` y saldo `-n/2`: para 1000 son 25000, 25500 y -500; para 10000
son 250000, 255000 y -5000. La suma final diaria coincide con el saldo.

## Resultados observados

| Movimientos | Modo | Mediana (ms) | p95 (ms) | Media (ms) |
| ---: | --- | ---: | ---: | ---: |
| 1000 | Directo | 0,374 | 0,461 | 0,423 |
| 1000 | Isolate.run | 0,871 | 1,140 | 0,943 |
| 10000 | Directo | 2,316 | 3,981 | 2,589 |
| 10000 | Isolate.run | 4,944 | 10,611 | 5,711 |

Totales y series equivalentes: **OK para ambos tamaños y modos**.
Una segunda ejecución, tras generalizar el cálculo de mediana sin cambiar el
algoritmo medido, obtuvo medianas directo/isolate de 0,372/0,911 ms con 1000 y
2,196/5,072 ms con 10000. No se mezclan sus muestras con la tabla de la primera
ejecución ni se selecciona la más favorable: se registra como comprobación de
variabilidad y conserva la misma conclusión de mayor latencia del isolate.
La ejecución final, después de corregir únicamente llaves de estilo y aprobar
flutter analyze, obtuvo medianas 0,364/0,955 ms (1000) y 2,425/5,245 ms (10000).
Sus p95 fueron 2,890/4,702 ms y 4,253/15,176 ms, respectivamente; medias
1,035/1,956 ms y 2,805/6,722 ms. También verificó todos los resultados.
Estas cifras registran una ejecución concreta; al repetir el comando cambiarán
con el sistema, temperatura, GC y carga del equipo. No son resultados Android
ni números de una prueba en modo debug o de una compilación de widgets.

## Evaluación de compute y decisión

La [documentación de compute](https://api.flutter.dev/flutter/foundation/compute.html)
establece que en plataformas nativas es equivalente a Isolate.run para ejecutar
la función con el mensaje. Se utilizó esa vía en Dart nativo para mantener el
benchmark independiente de Flutter. **No se ejecutó compute en una app Android**
y en web compute no crea un isolate separado.

En esta ejecución la vía aislada tuvo mayor latencia en ambos tamaños. El cálculo
directo de 10000 movimientos tuvo mediana 2,316 ms y p95 3,981 ms en este equipo.
Decisión: **no introducir compute en el Panel actual**, que usa siete movimientos
de demostración en el perfilado, agregados reutilizados y cálculo solo al cambiar
resumen/filtro. No hay evidencia aquí de que el cálculo bloquee su UI móvil.
Los frames lentos de Raster del taller no se resuelven moviendo esta suma a otro
isolate; son mediciones distintas.

Mayor latencia total no significa que un isolate nunca sea útil: puede liberar
el hilo de UI aunque tarde más. Si crece la carga real, medir la app en un
dispositivo representativo y decidir según el trabajo del hilo UI. No adoptar
un umbral universal ni descartar compute solo por estas cifras de escritorio.

## Limitaciones y evidencia

El benchmark no mide FPS, renderizado, lectura de Firestore, deserialización,
generación de datos, comparación de resúmenes de BlocSelector ni composición
de widgets. Usa 24 categorías y 365 días: no es el peor caso con una categoría
y una fecha única por fila. No se hicieron mediciones de memoria, energía ni
significancia estadística. La comparación de rendimiento visual del taller se
conserva en [informe_rendimiento.md](informe_rendimiento.md), por separado.

**Captura pendiente:** salida del ejecutable con ambos tamaños, las dos vías,
las estadísticas y la confirmación de resultados equivalentes.
