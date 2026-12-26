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
`compute` a partir de estos datos. Tampoco se añade `RepaintBoundary` solo por
la presencia de barras rojas; falta observar el repintado y su alcance.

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

Todavía **no hay resultado después de una optimización**, ni se declara
completado el paso 10. Este documento se actualizará con la evidencia real.

Referencia: [Performance view de Flutter](https://docs.flutter.dev/tools/devtools/performance).
