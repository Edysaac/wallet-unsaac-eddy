# Sesión 9 · Informe de rendimiento (en elaboración)

## Entorno y alcance

- Medium Phone, Android 17/API 37, x64, emulator-5554; motor Impeller.
- Flutter 3.47.5, Dart 3.13.4 y DevTools 2.60.0.
- Modo **profile**, iniciado con:

  ```powershell
  flutter run --profile -d emulator-5554 --no-pub --dart-define=AUTH_LOCAL=true
  ```

- Cuenta local de demostración y siete movimientos en memoria. El perfilado
  no requiere claves REST ni modificar movimientos de Firebase.
- Flujo indicado: iniciar sesión, abrir Panel, cambiar Todos → Ingresos →
  Egresos → Todos y desplazarse por las gráficas. La captura no identifica
  por sí sola la acción exacta que produjo cada frame.

## Evidencia inicial proporcionada por el estudiante

| Dato visible | Resultado |
| --- | --- |
| Frame seleccionado | 653 |
| Diagnóstico DevTools | Raster Jank Detected |
| Fase Paint de UI | 2,1 ms |
| Fase Raster | 25,6 ms |
| Promedio visible de la grabación | 44 FPS |
| Referencia visible | 60 FPS; presupuesto aproximado 16,7 ms |

**[Insertar captura inicial de Frames y captura de Frame Analysis del frame 653.]**

En una grabación anterior, el estudiante mostró 41 FPS de promedio sin detalle
de un frame. No es una comparación antes/después: esa conexión se interrumpió
y se realizó otra grabación, sin cambios al código de renderizado.

## Interpretación y limitaciones

El Raster del frame seleccionado supera el presupuesto de referencia en unos
8,9 ms. La fase Paint mostrada no equivale al tiempo total de UI. El promedio
44 FPS pertenece al intervalo visible/registrado, no a toda la aplicación ni
a una estadística de múltiples recorridos controlados.

Existe evidencia de un frame lento de rasterización. **No se ha identificado
todavía su causa ni una gráfica concreta responsable.** Un cálculo en otro
isolate no soluciona por sí mismo trabajo de Raster: no hay base para añadir
`compute` a partir de estos datos. La presencia de barras rojas no demuestra
por sí sola que un RepaintBoundary vaya a mejorar el resultado.

Los tiempos incluyen las condiciones del emulador, GPU virtualizada y carga
del equipo. No se extrapolan a rendimiento de un dispositivo físico ni se
presenta 44 FPS como tasa constante de la aplicación.

## Diagnóstico complementario y comparación pendientes

1. Guardar/exportar la captura original desde DevTools antes de limpiar datos.
2. En Enhance tracing habilitar Track paints para una grabación diagnóstica.
3. Repetir el mismo recorrido y seleccionar un frame lento; revisar Timeline
   Events para localizar los elementos que se repintan y su coste.
4. Evaluar una intervención concreta solo cuando el diagnóstico la justifique.
   El panel ya usa BlocSelector, series agregadas y reutilización de resultados.
5. Para comparar tiempos, desactivar el trazado adicional y repetir la misma
   carga y recorrido antes/después: el trazado tiene su propio coste.
6. Registrar números, capturas, decisión y limitaciones. Si no hay mejora
   reproducible, no afirmar optimización ni conservar complejidad innecesaria.

## Diagnóstico complementario recibido y prueba acotada

Con Trace paints activado, la captura del frame 741 muestra **UI Jank Detected**,
Paint **40,4 ms**, Raster **7,2 ms** y promedio visible **40 FPS**.
Timeline Events muestra `PAINT (root)`, `PAINT` y `RenderSingleChildViewport`.
Esto registra repintado en el área desplazable, pero no cuantifica todavía el
coste individual de cada gráfica. El trazado añade sobrecarga: los 40 FPS no
constituyen una regresión respecto de la captura inicial sin instrumentación.

Se preparó una intervención experimental: un RepaintBoundary alrededor de cada
DashboardChartFrame, para separar la tarjeta y sus gráficas del repintado del
viewport. No altera datos, cálculos ni filtros. Hipótesis: evitar propagación de
repintados entre tarjetas durante desplazamiento/animaciones. Aún **no está
demostrada** y añade capas; debe retirarse si la comparación no muestra utilidad.
No se presenta como solución confirmada a los 25,6 ms de Raster.

Verificación de la intervención: flutter analyze sin incidencias y 31 pruebas
de dominio, panel, casos límite, comparación mensual y CSV aprobadas. No se
añadió una prueba que simplemente compruebe la existencia del wrapper.

## Observación posterior y decisión del paso 10

La nueva compilación profile se midió con Trace paints desactivado y el mismo
conjunto local. El procedimiento indicado fue abrir el Panel para calentar,
volver a Billetera, limpiar y repetir el recorrido. La captura posterior del
estudiante muestra **49 FPS**, frame **296**, Paint **0,2 ms**, Raster **9,3 ms**
y el diagnóstico **No jank detected** para ese frame. Persisten barras rojas
en otros frames de la misma captura.

| Captura sin Trace paints | Promedio visible | Frame | Paint | Raster |
| --- | ---: | ---: | ---: | ---: |
| Inicial, sin aislamiento añadido | 44 FPS | 653 (jank de Raster) | 2,1 ms | 25,6 ms |
| Posterior, con aislamiento | 49 FPS | 296 (sin jank) | 0,2 ms | 9,3 ms |

Decisión: se conserva por ahora el aislamiento, como intervención acotada que
no alteró funciones y cuya observación posterior es favorable. **No se declara
una ganancia causal demostrada ni resolución del jank.** Son grabaciones
separadas en emulador y frames seleccionados distintos, no muestras repetidas
equivalentes ni percentiles de toda la carga. No se usa la sesión instrumentada
de 40 FPS como línea base. La evidencia no permite afirmar una mejora porcentual
global o sostenida; un análisis de capas y varios recorridos A/B siguen siendo
recomendables antes de generalizar el resultado a producción.

No se añadió compute: el diagnóstico principal fue de repintado/raster y la
carga es pequeña. BlocSelector y agregados reutilizables ya estaban presentes.
Se completó la revisión del paso 10 con una intervención y una comparación
observacional, documentando expresamente sus límites y el jank restante.

La suite completa se volvió a ejecutar después de la intervención: **324 pruebas
aprobadas**, flutter analyze sin incidencias y cobertura actualizada
**2451/2798 (87,60 %)**. No se presenta como una nueva ejecución de la integración
Android: su resultado previo de una prueba aprobada está documentado aparte.

Referencia: [Performance view de Flutter](https://docs.flutter.dev/tools/devtools/performance).
