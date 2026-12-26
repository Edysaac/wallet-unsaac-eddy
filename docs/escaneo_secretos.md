# Sesión 9 · Reto 3: escaneo de secretos

Rama `sesion-09-reto-3`. Herramienta: **Gitleaks 8.30.1**, binario oficial
Windows x64 descargado de su [release](https://github.com/gitleaks/gitleaks/releases/tag/v8.30.1).
Se verificó SHA-256 del ZIP contra el archivo de checksums de esa release antes
de extraerlo. El binario queda en `.tools/gitleaks/`, ignorado por Git; no se
publica como parte del código. No se desactivó validación TLS.

## Comando y alcance

Desde la raíz:

```powershell
python tool/scan_secrets.py
```

El [ejecutor](../tool/scan_secrets.py) acepta un gitleaks instalado en PATH o el
binario portable mencionado. Solo requiere Python estándar y Git. En una copia
nueva instalar la herramienta o descargar el binario y verificar su checksum
desde la release oficial. El comando no descarga ni envía el repositorio.

Internamente ejecuta:

```text
gitleaks git <repositorio> --log-opts="--all --full-history --no-textconv -m" --redact=100 --ignore-gitleaks-allow
gitleaks dir <instantánea temporal> --max-archive-depth=2 --redact=100 --ignore-gitleaks-allow
```

- Historial: todas las referencias Git locales disponibles, incluidas ramas y
  referencias remotas ya presentes; se consideran diffs de merges con `-m`.
  No se ejecutó fetch ni se afirma cobertura de referencias que no existen aquí,
  reflogs, objetos inalcanzables o secretos en GitHub fuera del repositorio local.
- En la primera medición había 284 commits alcanzables; Gitleaks reportó 107
  commits con parches analizados. No se presentan ambos contadores como iguales:
  merges, commits vacíos y filtros del motor de Git afectan sus estadísticas.
- Árbol: instantánea de archivos existentes enumerados con git ls-files
  --cached --others --exclude-standard. Incluye modificaciones de trabajo y
  archivos no ignorados; no escanea `.git`, dependencias, cachés ni credenciales
  locales ignoradas. La primera ejecución del wrapper incluyó 304 archivos.
  El contador puede cambiar al añadir la documentación de este mismo reto.
- El PAT local y configuraciones ignoradas se excluyen deliberadamente: su
  exclusión no equivale a certificar que todo el disco carece de secretos.
- No se añadieron allowlists, fingerprints ni baselines para ocultar avisos.
  El wrapper evita heredar configuraciones Gitleaks por variables de entorno,
  no aplica comentarios gitleaks:allow y evita heredar .gitleaksignore.
- La salida del detector está redactada y el wrapper solo imprime conteos,
  reglas y rutas: nunca Match, Secret ni líneas de contenido. Los reportes JSON
  se crean en una carpeta temporal y se eliminan al terminar. No se crean .log
  de comandos dentro del proyecto ni se añaden reportes crudos a Git.

## Resultado real

| Alcance | Avisos | Regla / ubicación |
| --- | ---: | --- |
| Historial | 20 | gcp-api-key, lib/firebase_options.dart |
| Árbol actual | 5 | gcp-api-key, lib/firebase_options.dart |

Las 20 apariciones históricas corresponden a cinco campos de configuración
Firebase repetidos en cuatro commits, no a 20 credenciales privadas distintas.
No se detectó un PAT de GitHub ni una clave privada en este alcance bajo las
reglas de Gitleaks. **Esto no constituye garantía de ausencia absoluta.**

El detector devuelve código 1 con avisos. El wrapper conserva ese código y
**no imprime “cero secretos” ni marca un resultado limpio artificialmente**.
Un error operativo se distingue de las detecciones y no se declara completo.

## Clasificación, correcciones y rotación

Las coincidencias están en los parámetros apiKey de FirebaseOptions. Firebase
explica que sus claves de cliente identifican el proyecto, no autorizan por sí
solas el acceso a datos, y pueden publicarse si se usan exclusivamente con las
APIs Firebase y tienen restricciones apropiadas. No son equivalentes a un PAT
personal, contraseña ni clave privada de una cuenta de servicio.

**Evidencia externa recibida:** la captura de Credenciales muestra claves iOS,
Android y Browser creadas por Firebase, cada una restringida a 25 APIs. Al revisar
Android, el estudiante compartió la lista: Cloud Datastore, Cloud Firestore,
Cloud Logging, Cloud SQL Admin, Cloud Storage for Firebase, FCM Registration,
Firebase AI Logic, App Check, App Distribution, App Hosting, App Testers,
Hosting, In-App Messaging, Installations, Management, ML, Phone Number
Verification, Realtime Database Management, Remote Config, Remote Config
Realtime, Rules, SQL Connect, Identity Toolkit, ML Kit y Token Service.

La lista aportada no contiene Generative Language API. Firebase AI Logic y
Cloud Logging sí aparecen en la tabla oficial de APIs relacionadas con Firebase:
no se confunden con una clave secreta directa de Gemini. Las coincidencias se
clasifican como configuración cliente Firebase, no como PAT o clave privada.
La evidencia se recibió del estudiante; no se consultaron valores de claves
ni la configuración remota mediante la API de administración.

**Hallazgo de endurecimiento:** 25 APIs es más amplio que el uso actual de
Wallet (Auth y Firestore). Antes de publicar, evaluar qué entradas adicionales,
como Cloud SQL Admin y servicios no utilizados, se necesitan realmente y
reducirlas solo después de probar. No se afirma que todas las APIs de esa lista
sean necesarias ni que se hayan auditado a fondo restricciones de aplicación,
cuotas o App Check. La lista detallada de iOS/Browser no se revisó por separado;
su captura confirma el número de restricciones, no que sean idénticas.

La captura posterior muestra Restricciones de aplicaciones = Ninguno. Es un
control distinto de las 25 restricciones de API: no se presenta la clave como
vinculada a un paquete/certificado Android. Se conserva como recomendación de
endurecimiento antes de publicar, con prueba de compatibilidad de la firma;
no se modificó esa opción ni se solicitaron más capturas de la misma sección.

No se rotaron claves de forma automática ni se borró su configuración, pues
eso puede interrumpir la app y los avisos no prueban por sí mismos una exposición
de secretos. Si la revisión descubre uso como clave secreta de otra API o una
credencial privada expuesta, revocarla/rotarla primero con su proveedor, revisar
actividad y reemplazarla fuera de Git. Quitar un archivo o añadirlo a .gitignore
no elimina el valor del historial. Cualquier reescritura de ramas publicadas
requiere coordinarse con el propietario: no se hizo force-push ni limpieza de
historial silenciosa.

Correcciones de proceso realizadas: escaneo reproducible de ambas superficies,
salida redactada, herramienta fuera de Git y documentación del alcance y avisos.
La exclusión existente de credenciales locales se conserva. No se añade una
excepción general para claves Google que pudiera ocultar futuras exposiciones.

## Incidencia de documentos históricos

El primer intento se interrumpió por el filtro Git diff.astextplain.textconv
al procesar un archivo temporal Word de un commit antiguo. Era un escaneo parcial
y sus cinco avisos no se tomaron como resultado final. Se repitió con
--no-textconv para no ejecutar ese filtro, sin modificar documentos, reglas ni
la configuración de Git. La segunda medición terminó sin error operativo.

Git analiza parches de texto: no se afirma inspección completa del contenido
binario de todos los documentos históricos. La instantánea actual permite
inspección de archivos y archivos anidados hasta profundidad 2 por el detector.

## Evidencia y estado de aceptación

Captura del wrapper recibida: ambos conteos y aviso de revisión, sin valores.
Captura de Credenciales recibida y lista Android aportada en texto. **Se cierra
la actividad de escaneo y clasificación con avisos documentados:** no se
identificó una credencial privada expuesta que requiera rotación a partir de
estas detecciones. Esto no equivale a una garantía de cero secretos ni declara
resueltas las recomendaciones de endurecimiento antes de publicar.
El detector conserva código 1; no se fuerza un resultado verde ocultando avisos.

Referencias: [Gitleaks](https://github.com/gitleaks/gitleaks) y
[Claves API para Firebase](https://firebase.google.com/docs/projects/api-keys).
