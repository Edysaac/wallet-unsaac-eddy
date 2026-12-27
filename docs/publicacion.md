# Sesión 10: publicación y verificación local

Fecha de ejecución: 27/12/2026. Versión del taller: `10.0.0+10`.

**Lectura del registro:** los tamaños/rutas sin flavors de este documento son la
evidencia histórica del taller. Desde el [reto 3](entornos.md), los comandos
vigentes seleccionan dev/prod y las salidas están separadas por flavor. No usar
un paquete antiguo como evidencia de una compilación nueva.

## Alcance acordado

Se realiza la preparación local. Por indicación del estudiante se excluyen las
operaciones que necesitan Play Console y el reto 1 de publicación pública.
No se creó una app en la tienda, no se subió una versión y no se instaló desde
Google Play. La exclusión no equivale a una aprobación de publicación.

## Resultado comprobado

| Elemento | Resultado |
| --- | --- |
| Rama del taller | `sesion-10`, desde el cierre de S9 |
| Análisis inicial | Sin observaciones |
| Suite inicial | 324 pruebas aprobadas; las 89 del material son de otro proyecto |
| Versión Android | `versionName=10.0.0`, `versionCode=10` |
| Identificador | `pe.edu.unsaac.wallet_unsaac` |
| SDK | mínimo 24, objetivo 36, compilación 36 |
| Firma | Release RSA 2048; almacén PKCS12 local con extensión `.jks` |
| AAB | 54 909 217 bytes; firma JAR verificada y certificado release coincidente |
| Validación | `bundletool 1.18.3 validate`, salida 0 |
| APK universal | 55 391 387 bytes; firmas APK v2 y v3 verificadas |
| Instalación local | Release instalada en emulador; estudiante informó capturas en celular |
| GitHub autenticado | No configurado en release: no se distribuye un PAT personal |

SHA-256 del certificado público de firma (no es una contraseña):

```text
47:05:71:03:67:37:92:84:97:25:F8:36:0F:BF:BC:63:1A:4A:31:3E:A3:1B:32:DF:21:09:34:B1:3F:AA:6C:17
```

Los resultados corresponden al taller antes de incorporar flavors. Los comandos
y nombres de salida actuales se describen en [entornos](entornos.md).

## Reproducir la firma y el build

1. Instalar Flutter, Android SDK y JDK; configurar Firebase para el identificador
   Android real. El archivo de servicios Firebase es local y no está en Git.
2. Crear el almacén con `keytool -genkeypair`, RSA 2048, validez 10000 días,
   alias `wallet-unsaac` y formato PKCS12. Introducir la contraseña en el prompt,
   nunca como argumento ni en un comando guardado.
3. Copiar [la plantilla](../android/key.properties.example) a
   `android/key.properties` y completar las dos contraseñas localmente.
   `storeFile=../keystore/wallet-unsaac.jks` se resuelve desde `android/app`.
4. Verificar que Git ignore el almacén y el archivo real. Respaldarlos fuera del
   equipo en un medio seguro. El respaldo local del almacén antiguo no sustituye
   el respaldo externo del nuevo.

```powershell
flutter pub get
flutter analyze
flutter test
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
.\android\gradlew.bat -p android :app:validateSigningRelease :app:signingReport --console=plain
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
```

No utilizar el archivo local del token GitHub en esta compilación. No activar
`AUTH_LOCAL` ni flags de simulación al producir el paquete final. Revisar el bloque
`Variant: release`: un `BUILD SUCCESSFUL` aislado no prueba que el reporte no
contenga un error de firma. Si falta la configuración local, el fallback debug
del taller permite desarrollo, pero ese paquete no debe distribuirse como release.

El AAB queda en `build/app/outputs/bundle/release/app-release.aab`. Conservar los
símbolos de esta compilación; no mezclar símbolos de builds distintos. Se hizo
una copia local en `android/keystore/symbols-10.0.0+10/`, ignorada por Git.
Respaldarla externamente antes de limpiar o eliminar archivos locales.

## Validar el AAB y generar el APK

Se descargó bundletool del repositorio oficial y se contrastó el SHA-256 del JAR:
`a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29`.
La herramienta está en `.tools/bundletool/`, ignorada por Git.

```powershell
$java = "C:\Program Files\Android\Android Studio\jbr\bin\java.exe"
$bundletool = ".tools/bundletool/bundletool-all-1.18.3.jar"
& $java -jar $bundletool validate --bundle=build/app/outputs/bundle/release/app-release.aab
& $java -jar $bundletool build-apks --bundle=build/app/outputs/bundle/release/app-release.aab --output=build/app/outputs/bundle/release/app-release.apks --mode=universal --ks=android/keystore/wallet-unsaac.jks --ks-key-alias=wallet-unsaac
```

El segundo comando solicita la contraseña; PKCS12 utiliza la misma para la clave.
El archivo `.apks` es un ZIP que contiene `universal.apk`; extraer esa entrada.
La ejecución automatizada local utilizó archivos de contraseña temporales fuera
del repositorio, eliminados al terminar. No se imprimieron sus contenidos ni se
incluyeron contraseñas literales en argumentos.

```powershell
& "$env:LOCALAPPDATA/Android/sdk/build-tools/36.0.0/apksigner.bat" verify --verbose --print-certs build/app/outputs/bundle/release/universal.apk
& "$env:LOCALAPPDATA/Android/sdk/build-tools/36.0.0/aapt.exe" dump badging build/app/outputs/bundle/release/universal.apk
```

La verificación del APK comprueba la firma; `validate` comprueba la estructura del
AAB. Ninguna de las dos sustituye probar los flujos funcionales ni una revisión
de Google. Un esquema de firma en `false` no es por sí solo un error: en este APK
se verificaron v2/v3, adecuadas al mínimo SDK 24.

## Incidencias y decisiones

- El primer almacén JKS no permitió recuperar la clave con la contraseña aportada.
  Se conservó junto a su configuración en un respaldo local ignorado; no se atacó
  ni se intentó recuperar por fuerza bruta. Se generó un nuevo PKCS12 y su firma
  se verificó antes de compilar.
- Java rechazó certificados al descargar dependencias. Se utilizó una copia
  temporal de su almacén estándar con el certificado local ya existente,
  seleccionada solo para el proceso. No se desactivó TLS ni se cambió la confianza
  global del JDK. Esa configuración no forma parte del AAB.
- La app release abrió en el emulador, pero Firebase Auth registró
  `Trust anchor for certification path not found` en la red inspeccionada por
  Avast. Se mantuvo TLS estricto; no se añadió el certificado local a release.
  El estudiante continuó la prueba y las capturas en su celular. El arranque lento
  se acompañó de poca RAM; detener Gradle liberó memoria.
- Para instalar la firma nueva en el emulador, el estudiante autorizó quitar la
  instalación debug. Se borraron sus datos locales, no los documentos remotos.
- La tarjeta GitHub muestra falta de configuración: es el reto 3 de S7. Un PAT
  personal embebido no es una solución de distribución; OAuth o un backend seguro
  son trabajo pendiente. No se declara esa funcionalidad operativa en release.

## Ficha preparada (paso 8, sin envío a la tienda)

**Nombre:** Wallet UNSAAC.

**Descripción corta:** Organiza ingresos y gastos, consulta tu saldo y visualiza tus movimientos.

**Descripción larga:**

Wallet UNSAAC es un proyecto académico para registrar y consultar ingresos y
gastos personales. Permite acceder mediante correo y contraseña, registrar
movimientos con categoría y fecha, buscar registros y revisar el saldo.

El panel presenta indicadores y gráficas a partir de los movimientos del usuario.
La aplicación también consulta el clima y la calidad del aire para una ubicación
fija de Cusco. No solicita la ubicación GPS del teléfono.

Incluye preferencias de tema y una opción para ocultar importes en pantalla.
No realiza transferencias, pagos ni conexiones con cuentas bancarias. El servicio
experimental de perfil GitHub no está configurado en este paquete de distribución.

**Material gráfico requerido, todavía no entregado a Play:** ícono propio de
512 × 512, gráfico destacado de 1024 × 500 y capturas reales del celular sin datos
personales. El ícono launcher actual procede de la plantilla; no se presenta como
identidad final aprobada. No se inventan capturas para completar la ficha.

**Contacto:** pendiente de un correo de soporte autorizado para publicación.
**Categoría propuesta:** Finanzas, sujeta a revisión en la consola.
**Clasificación:** cuestionario sin completar; no se asigna una edad oficial.

## Datos y privacidad: preparación del paso 9

Inventario técnico preliminar, no declaración enviada ni validación legal:

| Dato/flujo | Finalidad y tratamiento observado | Revisión pendiente |
| --- | --- | --- |
| Correo, UID y nombre de perfil | Firebase Auth para cuenta/acceso y edición de perfil | Verificar declaración de SDK y configuración del proyecto |
| Contraseña | Se entrega al SDK de autenticación; la app no la guarda en Firestore ni en sus estados | No incluirla en capturas, logs o documentos |
| Movimientos e identificadores de auditoría | Firestore bajo `users/{uid}/transactions`, con título, categoría, monto, tipo, fecha y auditoría | Declarar datos financieros/personales según el formulario real |
| Tema y privacidad visual | Preferencias locales; ocultar montos no cifra ni elimina registros | No afirmar cifrado de pantalla o borrado de datos |
| Clima/calidad del aire | Open-Meteo recibe coordenadas fijas de Cusco; las peticiones llevan metadatos de red | No confundir ciudad fija con obtención de la ubicación personal; revisar datos del proveedor |
| GitHub | Sin token en el build distribuible; el repositorio rechaza la petición antes de enviarla | Si se habilita, revisar autenticación, datos del perfil y política nuevamente |
| SDK y transporte | Firebase y proveedores pueden tratar datos técnicos del dispositivo/red | Completar inventario de terceros; no declarar «no recopila datos» |

No se declara automáticamente «no compartido» por usar proveedores: contrastar
sus términos y las definiciones del formulario. Se conserva HTTPS; no se promete
que toda configuración externa o todo almacenamiento esté auditado.

### Borrador de aviso de privacidad (no publicar sin completar)

Wallet UNSAAC es una aplicación académica de registro de finanzas personales.
Utiliza datos de cuenta para autenticación y almacena los movimientos introducidos
por el usuario en Firebase. Consulta servicios meteorológicos para coordenadas
fijas de Cusco; no accede al GPS del dispositivo. Los proveedores reciben los
datos necesarios y metadatos de las conexiones de acuerdo con sus servicios.

El proyecto no incorpora anuncios ni pagos bancarios. El acceso a movimientos se
restringe mediante autenticación y reglas por UID. La privacidad visual solo oculta
los importes en pantalla. Las solicitudes de cuenta y datos deberán dirigirse al
canal de soporte que el responsable designe antes de publicar.

**Pendiente antes de usarlo como política pública:** identificar al responsable y
su contacto, fijar retención y procedimiento de eliminación, revisar prácticas de
los proveedores y publicar una URL accesible. Actualmente no existe un flujo de
eliminación de cuenta en la app ni un recurso web para solicitarla. Borrar un
movimiento o cerrar sesión no elimina la cuenta. Esta brecha impide afirmar
preparación completa para una publicación pública.

Google distingue las pruebas exclusivamente internas (exentas del formulario Data
safety) de otros canales. Aquí se prepara el inventario por finalidad académica,
sin simular una presentación del formulario.

## Evidencias y cierre

Las capturas de firma, AAB y verificación fueron aportadas en la conversación.
El estudiante informó capturas del celular; aún no se incorporaron como archivos
al repositorio. Anexar únicamente las que realmente existan, con datos personales
ocultos. El [checklist](checklist_publicacion.md) separa completado, pendiente y
excluido. Video y póster no se consideran producidos por disponer de un guion.

## Referencias

- [Guía oficial Android de bundletool](https://developer.android.com/tools/bundletool).
- [Bundletool 1.18.3](https://github.com/google/bundletool/releases/tag/1.18.3).
- [Build y release Flutter Android](https://docs.flutter.dev/deployment/android).
- [Ofuscación Dart y límites](https://docs.flutter.dev/deployment/obfuscate).
- [Declaraciones de seguridad de datos](https://support.google.com/googleplay/android-developer/answer/10787469).
- [Eliminación de cuentas](https://support.google.com/googleplay/android-developer/answer/13327111).
- Guía de aplicación y material de lectura S10 proporcionados por el docente.
