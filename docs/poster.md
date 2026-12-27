# Estructura del póster E4 — Wallet UNSAAC

Este documento prepara contenido y distribución; no es todavía un póster gráfico
final ni incluye capturas inventadas. Sugerencia: una página A3 vertical, exportada
a PDF, texto legible a un metro.

## Encabezado

**Wallet UNSAAC: finanzas personales con Firebase y servicios REST**

Autor: CRUZ CCANCHI, EDDY ARNOLD — código 215882.
Curso: Desarrollo de Software II, IF616BIN — UNSAAC, 2026-II.
Docente: Mtro. Ing. Yover Collantes Valer.

## Problema y usuario

Organizar registros personales de ingresos y gastos y comprender su distribución.
Público de la demostración: estudiante que necesita consultar su saldo e historial.
No se ofrece intermediación bancaria, pagos ni asesoría financiera.

## Solución

- Acceso con Firebase Auth y movimientos separados por usuario en Firestore.
- Registro, edición, búsqueda, filtros y papelera recuperable.
- Indicadores y gráficas del panel.
- Clima y calidad del aire para Cusco mediante servicios REST.
- Preferencias de tema y privacidad visual de montos.

## Arquitectura (bloque central)

```mermaid
flowchart TB
  Vista[Flutter: Billetera / Panel / Perfil / Ajustes] --> Estado[Blocs y Cubits]
  Estado --> Dominio[Entidades y contratos]
  Adaptadores[Repositorios Firebase / HTTP] --> Dominio
  Adaptadores --> Firebase[Auth y Firestore con reglas por UID]
  Adaptadores --> REST[Open-Meteo: clima y aire]
```

## Evidencias que deben incorporarse

1. Captura real de billetera con datos de prueba y datos personales ocultos.
2. Captura real del panel, con filtros e importes coherentes.
3. Evidencia de firma release y verificación del paquete.

Indicadores verificables del taller: 324 pruebas Flutter aprobadas al inicio,
análisis sin observaciones, versión 10.0.0+10, AAB validado y APK con firmas v2/v3.
La cobertura 87,60 % corresponde a S9, no a una medición nueva de S10.

## Aprendizajes, alcance y brechas

Separar construcción, firma, validación e instalación. Proteger credenciales y
símbolos fuera de Git. No distribuir un PAT personal: GitHub autenticado permanece
sin configurar en release. La prueba local en celular no equivale a publicación
en Google Play; Play y reto 1 fueron excluidos del alcance actual.

## Pie y QR

Repositorio: https://github.com/Edysaac/wallet-unsaac-eddy

El QR del póster final debe apuntar a una revisión realmente subida o al video
real. La rama S10 todavía no se ha publicado: no presentar el contenido local como
visible en GitHub. Comprobar el enlace escaneándolo desde otro dispositivo.

Antes de exportar: añadir las capturas del estudiante, revisar contraste/tamaño,
generar y probar el QR y confirmar que el PDF no contiene credenciales ni datos reales.
