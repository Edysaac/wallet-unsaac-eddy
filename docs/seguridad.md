# Sesión 9 · Revisión de seguridad y ofuscación

## Alcance del paso 11

Revisión local del código y archivos versionados de `sesion-09`. No equivale a
auditoría MASVS completa ni certificación. No se modificaron reglas publicadas,
cuentas, permisos del proyecto Firebase ni tokens. No se imprimió ni se abrió
el contenido del archivo local de credenciales. El escaneo automatizado de todo
el historial se ejecutó en el reto 3; sus resultados y límites constan en el
informe específico.

| Control | Comprobación local / estado |
| --- | --- |
| Regla por propietario | [firestore.rules](../firestore.rules): requiere autenticación y coincidencia entre UID de sesión y segmento users/{uid}. No hay allow general de prueba. |
| Validación de datos | Solo campos autorizados; título y categoría acotados, monto positivo, tipo permitido y fecha timestamp. Se validan auditoría y deletedAt opcional. |
| Auditoría | createdBy coincide con UID; updatedAt usa request.time; create exige createdAt del servidor y update conserva autor/creación existentes. |
| Lectura y eliminación | Solo propietario; el borrado definitivo está permitido al dueño, coherente con el diseño actual. |
| Reglas en Firebase | El estudiante compartió el contenido en respuesta a la solicitud de revisar las reglas publicadas. Coincide con firestore.rules. Es contraste textual aportado por el usuario, no una consulta remota independiente del asistente; captura visual confirmada. |
| Credenciales Git | git check-ignore confirmó config/github.local.json, google-services.json, key.properties, certificado local y build/symbols. git ls-files solo enumera el ejemplo de config, no esos archivos locales. Esto no demuestra ausencia de secretos en todo el historial. |
| Configuración REST | [ApiConfig](../lib/core/config/api_config.dart) usa String.fromEnvironment; no contiene el token real. La configuración de compilación no es un almacén secreto seguro dentro del APK. |
| Transporte GitHub | HTTPS a api.github.com, sin redirecciones del Bearer; timeout y mensajes de dominio sin cuerpo de respuesta ni token. |
| Credenciales en eventos | Los eventos de login/registro/reset no imprimen sus campos en toString. La revisión localizada no sustituye un escáner de todo el repositorio. |
| Confianza TLS local | Solo debug utiliza el certificado opcional local. El sourceSet es debug y DebugNetworkTrust verifica kDebugMode. No se encontró un callback para aceptar cualquier certificado en el código revisado. |
| Rutas | Panel y flujo financiero protegidos por autenticación; las pruebas no sustituyen las reglas del servidor. |
| Firma release | **Hallazgo pendiente**: build.gradle.kts sigue usando firma debug para release. No se presenta una compilación académica como apta para publicar. |

### Tres hallazgos priorizados de esta revisión local

1. **Alta, antes de distribuir:** un token personal inyectado por dart-define
   queda dentro del binario y puede extraerse. No distribuir un APK con el PAT
   personal de demostración. Para producción diseñar autorización por usuario
   o servicio backend; no basta con ocultar el archivo de Git u ofuscar.
2. **Alta, antes de publicar:** configurar firma release propia y custodia de
   sus claves. No se generó un keystore ni se cambió la firma sin un proceso de
   publicación definido.
3. **Media, verificación backend:** el contenido aportado por el estudiante
   coincide con el archivo local y confirmó la captura de la consola.
   El reto 1 ejecutó 20 pruebas contra emulador, sin desplegar reglas. Existen pruebas en
   [test/firestore_rules](../test/firestore_rules), procedentes de S6; se
   ampliaron y ejecutaron como parte del reto 1, sin tocar producción.

Estos hallazgos son del asistente y la revisión local con el estudiante:
**no son una revisión por pares independiente**. El paso 14 requiere que otra
persona revise el repositorio y registre sus propios resultados. Queda pendiente.

## Paso 12 · Ofuscación documentada

Comando de compilación Android release, sin incorporar el PAT de demostración:

```powershell
flutter build apk --release --obfuscate --split-debug-info=build/symbols
```

Alternativa para distribución una vez configurada la firma:

```powershell
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
```

El paso de la guía pide documentar la ofuscación: **no se ha ejecutado esta
compilación release ni se afirma disponer de símbolos generados**. Profile no
es una compilación ofuscada. Los comandos no incluyen el archivo local del PAT.

La ofuscación renombra símbolos de Dart, no cifra recursos ni protege secretos
embebidos; tampoco sustituye reglas, autenticación ni firma. Conservar los
símbolos generados por versión y arquitectura en un respaldo privado fuera de
la carpeta build antes de ejecutar flutter clean, ya que build es regenerable.
No versionar ni publicar los símbolos junto con el paquete.

Para un fallo real, usando los archivos de esa misma versión/arquitectura:

```powershell
flutter symbolize -i ruta/al/stacktrace.txt -d ruta/al/app.android-arm64.symbols
```

Las rutas del último comando son ejemplos a reemplazar, no archivos existentes.
No se crean registros .log para esta actividad.

## Evidencia y pendientes

- Captura de consola Firebase: reglas publicadas, UID y validaciones, sin datos
  personales ni credenciales. No publicar cambios por el solo hecho de capturar.
  Contenido textual recibido y contrastado con firestore.rules, sin diferencias.
- Documento local: revisión y comandos anteriores, disponibles para captura.
- Reto 1: 20 pruebas de reglas aprobadas en emulador; captura del resultado confirmada.
- Reto 3: historial y árbol no ignorado escaneados con Gitleaks; 20 avisos
  históricos y 5 actuales clasificados como configuración cliente Firebase.
  El estudiante aportó la lista restringida de Android, sin Generative Language
  API. Queda revisar mínimo privilegio de las APIs adicionales antes de publicar;
  ver [escaneo_secretos.md](escaneo_secretos.md).
- La captura de restricciones de aplicaciones muestra Ninguno. No anula las
  restricciones de API; vincular la clave a la aplicación/firma sigue pendiente
  de evaluar y probar antes de distribución. No se cambió la consola.
- Firma release, diseño de credenciales de producción y revisión por pares:
  no completados por esta actividad.

Referencias consultadas: [Firebase security checklist](https://firebase.google.com/support/guides/security-checklist),
[OWASP MASVS](https://mas.owasp.org/MASVS/) y
[Ofuscación en Flutter](https://docs.flutter.dev/deployment/obfuscate).
