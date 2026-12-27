# Reto 2 S10 — integración continua

Rama: `sesion-10-reto-2`, desde el taller local `bebd5dc` de `sesion-10`.
No necesita Play Console ni realiza publicación, despliegue o envío a una tienda.

**Actualización en la rama del reto 3:** el workflow construye `--flavor prod`
con `config/prod.example.json`, verifica
`build/app/outputs/bundle/prodRelease/app-prod-release.aab` y conserva símbolos
de `build/symbols/prod/`. La rama independiente del reto 2 mantiene las rutas del
taller sin flavors. Ver [entornos](entornos.md) para la configuración vigente.
La ampliación del reto 3 dejó 334 pruebas Flutter aprobadas y analyze limpio;
el verificador de CI se ejecutó sobre el nuevo AAB prod y sus símbolos. La
ejecución alojada continúa pendiente; las 324 pruebas del registro inferior
corresponden a la validación original de la rama independiente del reto 2.

## Qué se implementó

[Workflow](../.github/workflows/flutter-ci.yml) y
[auxiliar de credenciales/firma/artefactos](../tool/ci_android_release.py).

| Job | Disparador | Operaciones | Credenciales |
| --- | --- | --- | --- |
| `quality` | Push en main/sesion-10*, pull request o ejecución manual | Pub get respetando lockfile, analyze y test | Ninguna credencial de firma/Firebase |
| `release` | Solo workflow_dispatch con build_release=true y quality aprobado | Runner nuevo, JDK 17, SDK 36, firma temporal, AAB ofuscado, verificación y artefacto cifrado | Secrets de Actions, solo en pasos que los usan |

Flutter se fija en 3.47.5, la versión utilizada localmente. Los jobs usan
ubuntu-24.04 y las acciones externas están fijadas a commits completos, no a
etiquetas mutables. Se contrastaron sus referencias en los repositorios oficiales.
Checkout no conserva credenciales; los permisos globales son `contents: read`.
La compilación no se ejecuta para PR y no se usa `pull_request_target`.

El job de release tiene otro checkout/runner, sin caché Flutter ni Gradle
configurada por este workflow. Reconstruye la configuración desde secrets y
rechaza sobrescribir archivos existentes. Esto define un build limpio de CI;
su ejecución alojada no se considera probada por la validación local de Windows.

## Secrets necesarios para la compilación manual

En el repositorio: Settings → Secrets and variables → Actions → New repository
secret. No escribir los valores en YAML, commits, capturas, comentarios o chat.

| Nombre | Valor que debe guardar el propietario |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Base64 del almacén PKCS12 release activo, no del respaldo antiguo |
| `ANDROID_STORE_PASSWORD` | Contraseña del almacén activo |
| `ANDROID_KEY_PASSWORD` | Contraseña de la clave; igual en el PKCS12 de este taller |
| `ANDROID_KEY_ALIAS` | `wallet-unsaac` |
| `GOOGLE_SERVICES_JSON_BASE64` | Base64 de la configuración Android que coincide con el applicationId |
| `RELEASE_ARTIFACT_PASSPHRASE` | Frase independiente de al menos 20 caracteres para cifrar los artefactos |

Base64 es codificación, no cifrado. Su protección depende de guardarlo como secret.
Los archivos pequeños del taller caben en secrets; si cambian, revisar el límite
de tamaño y usar el mecanismo seguro adecuado, sin dividirlos en texto público.

Para copiar Base64 al portapapeles sin imprimirlo en PowerShell:

```powershell
Set-Clipboard -Value ([Convert]::ToBase64String([IO.File]::ReadAllBytes((Resolve-Path 'android/keystore/wallet-unsaac.jks').Path)))
```

Pegarlo únicamente en el valor del secret correspondiente. Para el JSON, repetir
con la ruta `android/app/google-services.json`. Sobrescribir el portapapeles al
terminar. Las contraseñas se introducen directamente en el formulario de secrets,
no en comandos que queden guardados en el historial.

No se necesita un PAT GitHub personal para ejecutar este workflow. El token
temporal administrado por Actions es distinto del token de la función GitHub S7.
`GITHUB_API_TOKEN` se fija vacío y `AUTH_LOCAL=false` en el build distribuible.

La huella pública esperada se fija en `RELEASE_CERT_SHA256` en el job de release:
`47057103673792849725f8360fbfbc631a4a313ea31b32df210934b13faa6c17`.
Si se cambia deliberadamente la identidad de firma, revisar esta huella y la
estrategia de actualizaciones; no sustituirla para ocultar un error de certificado.

## Tratamiento de credenciales

`prepare` valida los secrets antes de escribir. Comprueba que el JSON contenga
el paquete Android esperado; no modifica archivos locales existentes. Escribe
el almacén en `runner.temp`, configura una ruta absoluta y escapa valores para
`java.util.Properties`, incluyendo barras, espacios y Unicode.

Los valores no se imprimen ni se pasan como argumentos literales a herramientas.
La limpieza `always()` solo elimina archivos asociados a una marca del workspace
creada por el auxiliar; una marca ajena se rechaza. El runner alojado es efímero.
Como en cualquier CI, una interrupción abrupta puede impedir ejecutar un paso de
limpieza: no usar estas credenciales en runners compartidos persistentes sin una
política adicional de aislamiento/limpieza.

No se guarda caché del workspace ni se suben key.properties, el almacén, el JSON
de Firebase, el certificado local del antivirus o archivos de tokens.

## Artefacto y conservación de símbolos

Después de verificar integridad, certificado release y presencia de símbolos,
el auxiliar genera un paquete con:

```text
app-release.aab
symbols/app.android-arm.symbols
symbols/app.android-arm64.symbols
symbols/app.android-x64.symbols
build-info.json
```

`build-info.json` contiene commit, identificador de ejecución y SHA-256 de cada
archivo. El listado de arquitecturas refleja el build actual; se empaquetan los
símbolos efectivamente generados. Se conserva su asociación con ese AAB.

El tar temporal se cifra mediante GnuPG/AES-256 y se elimina al terminar.
**Solo se sube `wallet-release.tar.gz.gpg`**, no el AAB ni símbolos en claro.
Esto también protege los metadatos/símbolos nativos que puede contener el AAB en
un repositorio público. La frase llega a GnuPG por stdin, no por un argumento.

El artefacto se denomina `wallet-release-<run_number>-<commit>` y se conserva
7 días en Actions. Descargar y respaldar de forma segura antes del vencimiento;
la retención de Actions no es un respaldo permanente. Custodiar por separado la
frase de descifrado. La subida al almacén de artefactos no publica en Google Play.

Para recuperar el contenido en un directorio privado con GnuPG instalado:

```text
gpg --output wallet-release.tar.gz --decrypt wallet-release.tar.gz.gpg
tar -xzf wallet-release.tar.gz
```

GnuPG solicitará la frase. Revisar `build-info.json`, conservar los símbolos y no
subir los archivos descifrados a Git. Las mismas precauciones aplican a las
descargas que el navegador deje en carpetas sincronizadas.

## Activar y comprobar en GitHub (pendiente)

1. Publicar la rama cuando el estudiante solicite subirla. Actualmente no se ha hecho.
2. Confirmar que Actions está habilitado y observar el job `quality` del push.
3. Crear los seis secrets con sus valores reales; no enviar esos valores al asistente.
4. Si el workflow aún no está en la rama predeterminada, GitHub puede no mostrar
   el botón Run workflow. Integrarlo mediante el flujo de revisión acordado;
   no sobrescribir ni forzar main para obtener el botón.
5. Ejecutar el workflow desde una revisión de confianza, seleccionando
   `build_release=true`. No usar código arbitrario de colaboradores con secretos.
6. Verificar quality y release en verde, descargar el artefacto cifrado,
   descifrarlo en privado y revisar su trazabilidad.
7. Guardar capturas de jobs y del nombre del artefacto, nunca de valores de secrets.

### Preparación remota del 27/12/2026

Se publicaron las tres ramas S10 y se configuraron los seis secrets mediante
GitHub CLI, usando la credencial de Git previamente autorizada. Solo se listaron
sus nombres y fechas, nunca sus valores. La frase de artefactos se conserva en
`android/keystore/ci-artifact-passphrase.local.txt`, ignorada por Git; respaldarla
en un gestor seguro sin incorporarla a capturas ni al informe.

Actions está habilitado. El primer intento de workflow_dispatch sobre sesion-10
devolvió HTTP 404 y no se registró ningún run; no se interpreta como éxito ni se
repite una solicitud aceptada. Se está comprobando la activación por push de la
rama de sesión. Main no se modificó. La ejecución y los artefactos alojados aún
no se consideran verificados.

Se autorizó añadir únicamente el workflow a main; commit `f343ac9`. GitHub lo
registró y aceptó la ejecución manual sobre sesion-10. El primer run
`52172124712` aprobó calidad y falló al preparar Android porque sdkmanager no
estaba en PATH del runner. Se corrige con setup-android fijado a un commit,
instalando herramientas/SDK y aceptando licencias antes de reconstruir secretos.
El fallo inicial se conserva como evidencia de diagnóstico, no como build exitoso.

El segundo run, `52172827767`, completó calidad, compiló el AAB y verificó su
certificado, pero falló al cifrar. No se subieron paquetes en claro. Se aísla
GnuPG en un homedir efímero privado, se cierra solo su agente y se conserva un
diagnóstico acotado sin frases de cifrado. Se añade un preflight con un fixture
público de prueba antes del build para verificar cifrado/descifrado en Linux.
Los nombres de hashes en build-info coinciden ahora con las rutas del tar.

## Verificación local y límites de la evidencia

- actionlint 1.7.12 verifica el YAML y las expresiones/contextos de GitHub Actions;
  la primera revisión detectó un contexto `runner` mal ubicado que fue corregido.
- El auxiliar verificó el AAB real del taller y sus tres archivos de símbolos.
- Pruebas locales con credenciales ficticias, workspace temporal y Java real
  comprueban rechazo de falta de datos/paquete incorrecto, no sobrescritura,
  conservación de valores Properties y limpieza limitada a archivos propios.
- Se comprueba rechazo de certificado distinto y empaquetado, cifrado y
  descifrado de una copia temporal del AAB/símbolos reales. Se contrastan los
  hashes y se excluyen credenciales de los miembros del archivo.
- Pub get con lockfile, analyze y suite Flutter se ejecutan localmente como los
  comandos del job; no equivalen a un run alojado de Actions.

Resultado local del 27/12/2026: actionlint sin errores (sin shellcheck/pyflakes
externos), **15 comprobaciones del auxiliar aprobadas**, pub get respetando el
lockfile, analyze sin observaciones y **324 pruebas Flutter aprobadas**.
Las 15 comprobaciones no se suman al contador de pruebas Flutter.
Para la prueba GnuPG de Git/Windows se normalizaron sus rutas MSYS y se utilizó un
homedir efímero corto: las rutas largas del sandbox impedían iniciar su agente.
Se cerró únicamente ese agente temporal al terminar; no se modificó el llavero
del usuario. No se genera un archivo `.log` en el proyecto.

**Estado:** implementado y validado localmente;
ejecución real de ambos jobs, build en Ubuntu limpio y conservación/descarga del
artefacto en GitHub pendientes. No se genera una captura de éxito inexistente.
No se ejecuta la integración Android ni el emulador Firestore en este workflow;
sus resultados anteriores se contabilizan aparte.

## Referencias

- [Secrets en GitHub Actions](https://docs.github.com/en/actions/how-tos/write-workflows/choose-what-workflows-do/use-secrets).
- [Artefactos y retención](https://docs.github.com/en/actions/tutorials/store-and-share-data).
- [Flutter action](https://github.com/subosito/flutter-action).
- [actionlint](https://github.com/rhysd/actionlint).
- [Build Android Flutter](https://docs.flutter.dev/deployment/android).
