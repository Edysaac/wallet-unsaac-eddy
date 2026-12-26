# Sesión 9 · Reporte de cobertura

## Ejecución y alcance

Medición realizada el 25 de diciembre de 2026 en la rama `sesion-09`, después
de añadir diez pruebas del taller y ejecutar la integración Android por separado.
Entorno: Windows, Flutter 3.47.5 y Dart 3.13.4.

```powershell
flutter test --coverage
python tool/coverage_summary.py
```

Resultado de la suite con cobertura: **324 pruebas aprobadas**.
Resultado actualizado tras el aislamiento de repintados del paso 10:
**2451 / 2798 líneas = 87,60 %**, en **81 archivos**
registrados en [LCOV](../coverage/lcov.info). El archivo es regenerable y está
excluido de Git mediante `/coverage/`; no es un registro `.log`.
El [resumidor](../tool/coverage_summary.py) usa únicamente Python estándar,
normaliza separadores de rutas, une registros repetidos por archivo/línea y
considera cubierta una línea cuando alguna ejecución tiene contador positivo.

No se aplicó un filtro de exclusión manual a los archivos del LCOV, ni se
añadieron comentarios para ocultar líneas al cálculo. El porcentaje es de
**líneas registradas**, no de ramas, requisitos, seguridad o calidad global.
La integración en `emulator-5554` aprobada en el paso 7 es **1 prueba aparte**;
no se mezcló su cobertura con esta ejecución de pruebas de host.

## Desglose por capa

| Capa | Ejecutadas / registradas | Cobertura |
| --- | ---: | ---: |
| Dominio | 183 / 210 | 87,14 % |
| Datos | 397 / 514 | 77,24 % |
| Presentación | 1612 / 1754 | 91,90 % |
| Core y raíz | 259 / 320 | 80,94 % |
| **Total** | **2451 / 2798** | **87,60 %** |

Las capas se agrupan por los segmentos `domain`, `data` y `presentation` de la
ruta. Los restantes archivos pertenecen a core/raíz. No son promedios de
porcentajes: se suman los contadores de líneas.

## Caminos relevantes y brechas

| Archivo | Líneas | Interpretación y prioridad |
| --- | ---: | --- |
| [AuthBloc](../lib/features/auth/presentation/blocs/auth/auth_bloc.dart) | 116/120 | Faltan 72 y 162–164; revisar errores del stream y finalización de su suscripción. |
| [WeatherBloc](../lib/features/weather/presentation/blocs/weather/weather_bloc.dart) | 22/22 | Caminos de éxito, fallos y caché ejercitados; 100 % no prueba todos los órdenes temporales posibles. |
| [Repositorio de clima](../lib/features/weather/data/repositories/open_meteo_weather_repository.dart) | 46/47 | Falta línea 71: cabecera Authorization opcional cuando se configura una clave; el servicio público no la necesita. Probarla solo con un valor ficticio y cliente simulado. |
| [MovementsBloc](../lib/features/wallet/presentation/blocs/movements/movements_bloc.dart) | 96/98 | Faltan 91 y 93; revisar errores del stream reactivo. |
| [Agregación del panel](../lib/features/dashboard/domain/entities/dashboard_data.dart) | 76/91 | Las líneas no ejecutadas corresponden principalmente a getters de igualdad `props`; no justifican perseguir 100 % sin un comportamiento relevante. |
| [Comparación mensual](../lib/features/dashboard/domain/entities/expense_comparison.dart) | 22/24 | No se ejercita el getter de igualdad; los casos de cálculo se verifican. |
| [CSV](../lib/features/dashboard/domain/entities/dashboard_csv.dart) | 9/9 | Formato, filtros y caracteres especiales ejercitados. |
| [Repositorio Firestore](../lib/features/wallet/data/repositories/firestore_wallet_repository.dart) | 0/87 | Brecha de prioridad alta para futuras pruebas Dart contra emulador o un doble apropiado: consultas, mapeo, CRUD y errores. No se afirma cobertura del backend. |
| [Repositorio Firebase Auth](../lib/features/auth/data/repositories/firebase_auth_repository.dart) | 23/42 | Cobertura parcial del adaptador; los mocks del contrato no demuestran su conexión real a Firebase. |
| [Resumen mensual](../lib/features/wallet/presentation/widgets/month_summary_dialog.dart) | 0/29 | Añadir prueba del flujo visible y de datos/vacío antes que aserciones cosméticas. |

Los números de línea corresponden a esta revisión. Las pruebas JavaScript de
reglas de Firestore de sesiones anteriores no están instrumentadas por Dart y
no cubren las 87 líneas del repositorio. La prueba de integración de este taller
usa repositorios en memoria, por lo que tampoco acredita el acceso real a Firebase.

## Archivos ausentes y exclusiones justificadas

Hay **14 archivos Dart de `lib` ausentes del LCOV**. Su ausencia no implica
cobertura: sus líneas no están en el denominador 2798. Se distinguen:

- Contratos abstractos: repositorios de aire, autenticación, GitHub, billetera
  y clima. No contienen una implementación a ejecutar.
- Configuración y declaraciones: `api_config.dart`, `app_routes.dart`,
  `movement_filter.dart` y `firebase_options.dart`. Constantes, enumeraciones
  y configuración generada pueden no producir contadores; no se les asigna 100 %.
- Arranque y confianza de plataforma: `main.dart`, `firebase_bootstrap.dart`
  y `debug_network_trust.dart`. La suite usa una raíz inyectada; queda pendiente
  verificar estos caminos con el entorno correspondiente, sin secretos reales.
- Widgets `edit_movement_dialog.dart` y `trash_dialog.dart`: ausencia que debe
  revisarse para determinar su uso efectivo y el flujo que falta instrumentar.

No se eliminaron estos archivos para mejorar el porcentaje. Tampoco se incluyen
código de paquetes externos ni implementación nativa de plugins en el alcance
de la aplicación Dart registrado aquí. Los widgets de puro estilo no son la
prioridad frente a persistencia, fallos y cálculos financieros.

## Lectura del resultado y siguientes pasos

La guía informa 79,4 % para su proyecto de referencia. Este proyecto acumulado
no tiene el mismo código ni el mismo denominador: no se interpreta la diferencia
como una mejora comparable entre versiones. Aquí la referencia reproducible es
87,60 %, con las brechas descritas, sin afirmar que ese porcentaje garantice
seguridad, ausencia de errores ni calidad suficiente de cada aserción.

Prioridades: (1) persistencia Firestore y adaptador Auth; (2) errores de streams
y configuración opcional del cliente HTTP; (3) flujos de diálogo; (4) igualdad o estilo solo si
protegen comportamiento. No se añaden pruebas triviales solo para elevar cifras.
La medición original del paso 8 fue 2450/2797 (87,59 %) y sus capturas fueron
confirmadas. Tras añadir RepaintBoundary se repitió la suite con cobertura:
la nueva línea ejecutada explica el cambio de denominador y numerador; no se
atribuyen nuevas pruebas ni mayor calidad por esa variación mínima.
El perfilado se documenta por separado en [informe_rendimiento.md](informe_rendimiento.md).
