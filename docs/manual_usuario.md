# Manual de usuario — Wallet UNSAAC

Edición del taller S10, versión 10.0.0. Proyecto académico; no es una aplicación
bancaria ni ejecuta pagos o transferencias.

## 1. Instalación y acceso

Utiliza el APK release proporcionado por el responsable del proyecto. Un AAB no
se instala directamente. Android puede solicitar autorización de instalación a
la aplicación desde la que abras el APK; autorízala solo si reconoces el origen.
La instalación probada es local, no una descarga desde Google Play.

Abre Wallet UNSAAC. Introduce el correo y contraseña de tu cuenta Firebase y pulsa
**Ingresar**. **Crear cuenta** permite registrarte. Si olvidaste la contraseña,
utiliza **¿Olvidaste tu contraseña?** y revisa el correo indicado. La respuesta no
confirma públicamente si una cuenta existe. No utilices la contraseña del keystore:
la contraseña de firma y la de acceso a Wallet son cosas diferentes.

Necesitas Internet para acceder al servicio y sincronizar movimientos. La sesión
puede restaurarse mediante Firebase; cerrar la app no equivale a cerrar sesión.

## 2. Billetera y movimientos

La sección **Billetera** muestra saldo, ingresos, egresos y últimos movimientos.

1. Pulsa **Ingreso** o **Egreso**.
2. Introduce título, monto mayor que cero, categoría, tipo y fecha.
3. Guarda y espera a que termine la operación. El monto admite hasta dos decimales.
4. Comprueba el movimiento y los totales. Evita pulsaciones repetidas durante el guardado.

Pulsa un registro para ver su detalle. Usa el lápiz para editar sus datos y vuelve
a guardar. El ícono de eliminación envía el movimiento a la **Papelera**; deja de
participar en el resumen activo, pero no se borra definitivamente del servidor.
Desde la papelera puedes **Restaurar** el registro. Vaciar el historial es una
operación distinta: lee su confirmación antes de aceptarla y no la uses con datos
que necesites conservar.

La búsqueda por título o categoría puede combinarse con los filtros **Todos**,
**Ingresos** y **Egresos**. Una lista vacía por un filtro no significa pérdida de
datos. Cambia o limpia los filtros para recuperar la vista.

## 3. Panel

Abre **Panel** en la navegación inferior. Revisa los indicadores, filtros de
período/tipo/categoría y las gráficas; desplázate para ver todo el contenido.
Los resultados dependen de los movimientos y filtros activos. El panel es un
resumen informativo, no asesoría financiera.

## 4. Clima, aire y GitHub

La billetera contiene tarjetas de clima y calidad del aire para **Cusco**, obtenidas
de Open-Meteo. Es una ubicación fija: no representan necesariamente tu ubicación
actual ni requieren activar GPS. Si una consulta falla, usa **Reintentar**; ese
fallo no implica que se hayan eliminado tus movimientos.

La tarjeta **Servicio autenticado · GitHub** es una demostración académica de S7.
En el APK release actual no se distribuye un token personal y puede mostrar
«Falta configurar…». No escribas tu contraseña GitHub en Wallet ni compartas un
PAT para intentar quitar el aviso. La adaptación para distribución está pendiente.

## 5. Perfil, tema y privacidad visual

En **Perfil** puedes consultar tus datos de cuenta, editar el nombre para mostrar
y **Cerrar sesión**. El UID identifica internamente la cuenta: evita publicarlo
junto a correos o movimientos en evidencias.

En **Ajustes**, cambia el tema y la preferencia **Ocultar montos**. La ocultación
es visual; no cifra, borra ni restringe por sí sola los datos remotos. Para
proteger el acceso a tu cuenta, usa **Cerrar sesión** al compartir el dispositivo.

## 6. Problemas frecuentes

| Situación | Acción |
| --- | --- |
| Credenciales rechazadas | Revisa correo/contraseña de Wallet o restablece la contraseña |
| Cuenta distinta, lista distinta | Los movimientos están separados por usuario; verifica tu cuenta |
| Error de conexión | Comprueba Internet y vuelve a intentar; evita registros duplicados |
| Error inesperado solo en emulador | El entorno inspeccionado por antivirus puede rechazar TLS; reporta el mensaje, no desactives validación de la app |
| «Falta configurar» en GitHub | Limitación conocida del paquete sin PAT; no es un fallo de Firebase Auth |
| Error al instalar sobre una versión anterior | Puede haber firma diferente; solicita ayuda antes de desinstalar, ya que se borran datos locales |
| Cuenta/eliminación de datos | No hay todavía un flujo de eliminación de cuenta; no confundir papelera ni cierre de sesión con eliminación |

Para las capturas y la demostración utiliza datos de prueba. Oculta correo, UID,
contraseñas y cualquier información financiera personal. El canal público de
soporte todavía no está designado; comunícate con el responsable académico.
