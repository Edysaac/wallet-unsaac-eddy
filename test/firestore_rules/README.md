# Reto 1 · Sesión 9: reglas de Firestore automatizadas

## Requisitos

- Node.js 24.11.1 y npm 11.6.2 utilizados en este equipo.
- Firebase CLI 15.36.0 y JDK 25 de Android Studio utilizados para el emulador.
- Puerto local 8088 libre y dependencias instaladas en esta carpeta.
- Emulador Firestore disponible. En la primera ejecución Firebase CLI puede
  descargar su binario; no se necesita desplegar ni editar producción.

Desde la raíz del proyecto, en PowerShell:

```powershell
npm ci --prefix test/firestore_rules
powershell -NoProfile -File tool/test_firestore_rules.ps1
```

El lockfile fija las versiones resueltas. El script selecciona el JDK de Android
Studio cuando está en la ruta estándar de Windows; en otro equipo configurar
JAVA_HOME y PATH para un JDK compatible antes de ejecutarlo.
Versiones resueltas: @firebase/rules-unit-testing 5.0.2 y firebase 12.19.0;
emulador Firestore 1.22.0.

La ejecución usa [firebase.rules-test.json](../../firebase.rules-test.json),
solo Firestore en `127.0.0.1:8088` y el proyecto ficticio `demo-wallet-audit`.
La suite carga las [reglas reales del repositorio](../../firestore.rules) con
`@firebase/rules-unit-testing`. El entorno simula owner, other y usuario sin
autenticar; no usa cuentas, tokens ni proyectos reales.

`FIRESTORE_EMULATOR_HOST` lo proporciona `firebase emulators:exec`. La suite
rechaza variable ausente, hosts no locales y puertos inválidos antes de crear
el entorno. No hay ruta de reserva hacia producción.

El ejecutor crea una carpeta temporal fuera del repositorio para los archivos
internos que Firebase CLI/emulador generan automáticamente. No redirige la
salida de los comandos a archivos .log del proyecto. `emulators:exec` inicia
el servicio, ejecuta la suite y lo detiene; un caso fallido devuelve error.
La suite limpia datos de su proyecto demo y libera conexiones en finally.

## Casos comprobados

Se conservan 12 casos de S6 y se agregan 8 casos explícitos: **20 en total**.

1. Creación válida con autor y fechas del servidor.
2. Lectura propia devuelve existencia, título y monto esperados (nuevo).
3. Lectura sin autenticar rechazada (nuevo).
4. Creación sin autenticar rechazada (nuevo).
5. Creación ajena rechazada aun con autor del solicitante válido (nuevo).
6. Campo obligatorio ausente rechazado (nuevo).
7. Campo adicional rechazado (nuevo).
8. Monto cero rechazado (nuevo).
9. Título vacío rechazado (nuevo).
10. Edición válida conserva creación y autor.
11. Monto negativo rechazado.
12. Tipo desconocido rechazado.
13. Falsificación de createdBy rechazada.
14. Modificación de createdAt rechazada.
15. updatedAt que no sea del servidor rechazado.
16. Lectura ajena rechazada.
17. Borrado lógico conserva documento y auditoría.
18. Restauración ajena rechazada.
19. Restauración propia conserva ID y auditoría.
20. Migración controlada de auditoría de un documento antiguo.

Los casos inválidos conservan válidos los demás campos para no confundir un
rechazo por auditoría con la validación que se pretende probar. Los datos
heredados se preparan con reglas deshabilitadas solo dentro del emulador; las
operaciones objeto de prueba se hacen con reglas activas. assertFails verifica
denegación de permisos, no convierte cualquier error de conexión en éxito.

## Comparación con la evidencia manual

La consola de reglas de S5 permitió observar lectura propia autorizada y ajena
rechazada. En S9 el estudiante compartió el contenido publicado y confirmó la
captura. Eso documenta la consola y la versión mostrada, pero requiere repetir
la configuración manual para cada caso.

La suite automatizada repite 20 escenarios sobre el archivo local con datos
controlados y código de salida; no demuestra que producción tenga esa versión
publicada. Ambas evidencias se complementan. Estas 20 pruebas JavaScript no se
suman a las 324 pruebas Flutter ni a la integración Android, y no aumentan la
cobertura Dart del repositorio Firestore.

## Resultado ejecutado

**20/20 pruebas aprobadas**, código 0 y apagado automático del emulador.
Además se verificó la guarda contra variable ausente, host externo y puerto
fuera de rango: las tres ejecuciones se rechazaron antes de conectar. No se
cuentan como casos adicionales de reglas. Los avisos PERMISSION_DENIED de
escenarios inválidos son esperados por assertFails; no son fallos de la suite.
Cualquier rechazo inesperado de un caso válido o aceptación de un caso
prohibido hace fallar la ejecución. Captura del resultado confirmada.

## Incidencia local de TLS

La instalación npm encontró `UNABLE_TO_VERIFY_LEAF_SIGNATURE` por la confianza
HTTPS del equipo. Se añadió el certificado local existente mediante
NODE_EXTRA_CA_CERTS solo en el proceso de instalación. No se desactivó
strict-ssl, no se cambió la configuración global ni se publicó el certificado.
En equipos sin inspección HTTPS no se requiere ese ajuste.

Referencias: [Pruebas de reglas de Firebase](https://firebase.google.com/docs/rules/unit-tests)
y [Configuración de emuladores](https://firebase.google.com/docs/emulator-suite/install_and_configure).
