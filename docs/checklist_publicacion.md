# Checklist S10: estado real, no aprobación de tienda

Fecha: 27/12/2026. Alcance: taller local sin Play Console ni reto 1 público.
Ver [procedimiento y evidencias](publicacion.md).

## Taller

| Paso | Estado | Evidencia / pendiente |
| --- | --- | --- |
| 1. Rama y base S9 | Completado | `sesion-10`, analyze limpio y 324 pruebas |
| 2. Versionado | Completado | `10.0.0+10` en pubspec y APK |
| 3. Keystore | Generado localmente | PKCS12; falta confirmar respaldo externo del nuevo almacén |
| 4. Credenciales locales | Completado | Plantilla versionable; archivo real y almacén ignorados |
| 5. Gradle | Completado | Configuración release; certificado leído sin errores |
| 6. AAB | Completado | Build ofuscado y copia local de símbolos |
| 7. Verificación | Completado | bundletool validate y APK universal v2/v3 |
| 8. Crear app/ficha Play | Excluido en consola | Borrador local de textos; gráficos y contacto pendientes |
| 9. Datos y clasificación Play | Excluido en consola | Inventario/borrador local; sin cuestionario ni clasificación oficial |
| 10. Subir a pista interna | Excluido | No hay subida ni enlace real |
| 11. Instalar desde Play | Excluido | Instalación local no sustituye este paso |
| 12. Materiales E4 | Preparados en texto | Manuales, guion y estructura; grabación/póster final pendientes |
| 13. Sustentación | Preparación disponible | Preguntas en manual técnico; defensa no realizada |
| 14. Retos | Alcance local | Reto 1 excluido; reto 2 implementado, run alojado pendiente; reto 3 con flavors y pruebas locales |
| 15. Documentar | Preparado localmente | README y documentación; publicación Git pendiente de solicitud |
| 16. Revisión final | Parcial | Revisar brechas y completar las evidencias externas |

## Verificación funcional release

El estudiante informó capturas en celular y la limitación GitHub. No se asignan
resultados individuales a operaciones cuyo resultado no se confirmó por separado.

- [x] Instalación local del APK en emulador comprobada.
- [x] Versión 10.0.0/código 10 y ausencia de DEBUGGABLE comprobadas.
- [x] Estudiante informó capturas de la app en celular.
- [ ] Adjuntar y revisar las capturas reales del celular con datos ocultos.
- [ ] Registrar resultados individuales de login y restauración de sesión en celular.
- [ ] Registrar crear, editar, enviar a papelera y restaurar un movimiento de prueba.
- [ ] Registrar búsqueda, filtros, clima/calidad del aire y panel en el celular.
- [ ] Registrar cierre voluntario y regreso a pantalla de acceso.
- [x] GitHub sin PAT identificado como limitación; no se declara operativo.
- [x] Incidencia TLS del emulador documentada sin desactivar TLS en release.

## Antes de una eventual distribución pública (fuera del alcance actual)

- [ ] Adaptar o retirar del producto final la función GitHub que no está configurada.
- [ ] Implementar la solicitud de eliminación de cuenta/datos y el recurso web.
- [ ] Completar responsable, contacto, retención y política pública real.
- [ ] Revisar datos tratados por todos los SDK y proveedores.
- [ ] Preparar identidad gráfica y capturas reales, sin promesas engañosas.
- [ ] Verificar requisitos vigentes de SDK, políticas, firma y pruebas del canal elegido.
- [ ] Configurar Play App Signing y custodiar correctamente la clave de subida.

## Materiales y trazabilidad

- [x] [Manual de usuario](manual_usuario.md).
- [x] [Manual técnico](manual_tecnico.md).
- [x] [Guion de video de 3 a 5 minutos](guion_video.md).
- [x] [Estructura del póster](poster.md).
- [ ] Video real grabado y enlace autorizado.
- [ ] Póster final con evidencias y QR verificado.
- [ ] Respaldo externo confirmado de keystore, credenciales y símbolos.
- [ ] Informe Word S10 preparado con las evidencias reales al cerrar los retos.

## Reto 2: integración continua

- [x] Rama independiente `sesion-10-reto-2` desde el taller `bebd5dc`.
- [x] Workflow de análisis y pruebas sin credenciales, separado del build manual.
- [x] Preparación de credenciales efímeras, verificación de certificado y limpieza.
- [x] Conservación cifrada de AAB/símbolos y trazabilidad de la ejecución.
- [x] [Instrucciones de configuración y alcance](integracion_continua.md).
- [ ] Publicar la rama cuando el estudiante solicite la subida.
- [ ] Configurar secrets reales en GitHub, no en archivos versionados.
- [ ] Ejecutar y comprobar quality/release en runners limpios de GitHub.
- [ ] Descargar el artefacto alojado, verificarlo y respaldar símbolos externamente.

Los checks de implementación no sustituyen la evidencia de una ejecución real.

## Reto 3: flavors y datos separados

- [x] Rama `sesion-10-reto-3` desde el reto 2.
- [x] Identificadores y etiquetas dev/prod diferentes.
- [x] DEV sin bootstrap Firebase y sin selección de repositorios cloud.
- [x] APP_ENV coherente con flavor; URLs/clave opcional por dart-define.
- [x] 10 pruebas nuevas; 334 Flutter aprobadas y analyze limpio.
- [x] [Configuración y límites documentados](entornos.md).
- [x] Comprobar ambos APK, AAB prod y coexistencia instalada; detalles en entornos.
- [x] El estudiante confirmó las capturas del reto 3; falta recibir los archivos para revisarlos e incorporarlos al informe.
- [ ] Verificación remota funcional de la nueva prod en celular, sin extrapolar el login TLS fallido del emulador.
