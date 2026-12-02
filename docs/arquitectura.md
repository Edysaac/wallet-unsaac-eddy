# Arquitectura de Wallet UNSAAC — Sesiones 2, 3 y 4

## Autenticación y navegación actuales (S3 y S4)

`WalletApp` inyecta los contratos de autenticación y billetera por encima de
los Blocs y del router. `AuthRepository` se implementa mediante Firebase Auth
en Android configurado, o mediante el repositorio local para demostraciones.
`AuthUser`, fallos y contratos pertenecen al dominio. AuthBloc mantiene una
única suscripción al stream de sesión, sin guardar tokens ni contraseñas en estados.

```mermaid
flowchart TD
    SDK[Firebase Auth SDK] --> Adapter[FirebaseAuthRepository]
    Local[InMemoryAuthRepository] --> Contract[AuthRepository]
    Adapter --> Contract
    Contract --> Auth[AuthBloc]
    Auth --> Refresh[GoRouterRefreshStream]
    Refresh --> Router[AppRouter / redirect]
    Auth --> Messages[Listener de mensajes en la raíz]
    Router --> Public[Splash / Login / Registro]
    Router --> Detail[MovementDetailPage /movement/:id]
    Router --> Shell[StatefulShellRoute.indexedStack]
    Shell --> Wallet[Billetera /home]
    Shell --> Profile[Perfil /profile]
    Shell --> Settings[Ajustes /settings y /settings/:section]
    Wallet --> Movements[MovementsBloc]
    Detail --> Movements
    Settings --> Cubits[ThemeCubit / PrivacyCubit]
```

El guardián decide rutas; los mensajes se muestran en un listener separado.
Al arrancar, splash espera la sesión y retiene el destino privado de un enlace.
Con sesión restaurada continúa al destino; sin sesión lo descarta y exige login.
Después de resolver el arranque, Loading conserva la ubicación para mantener los
formularios. La pérdida de sesión redirige al acceso y cierra diálogos privados.
AuthBloc diferencia cierre solicitado y pérdida inesperada; el SDK gestiona la
persistencia y renovación de credenciales, sin copias de tokens en la app.

El router vive en un State estable bajo los providers, se conserva al cambiar
el tema y se libera junto con el adaptador del stream. Las tres ramas conservan
sus páginas y pilas con `goBranch`. Las secciones válidas de ajustes son
`appearance` y `privacy`; los parámetros desconocidos muestran una salida segura.
Los enlaces externos Android admitidos son `wallet://unsaac/movement/...`.
El detalle obtiene el id de la ruta y busca el movimiento en el Bloc, incluyendo
carga, fallo con reintento y estado no encontrado; respeta la privacidad del monto.

Pruebas finales: 192, incluidas cinco de navegación del taller, cinco de enlaces,
tres de sesión desde perfil y dos de ajustes. La protección del router controla
la interfaz; los servicios de datos deben aplicar su propia autorización.

Las siguientes secciones conservan el diseño de movimientos de S2, aún vigente.

## Diagrama de capas

```mermaid
flowchart TB
    subgraph P["Presentación (Flutter)"]
        UI["WalletHomePage<br/>BalanceCard · MovementTile"]
        BB["BlocBuilder / BlocProvider"]
        MB["MovementsBloc<br/>eventos y estados sellados"]
        TS["ThemeState"]
        TC["ThemeCubit"]
        PC["PrivacyCubit"]
    end
    subgraph D["Dominio (Dart puro)"]
        WS["WalletSummary · Movement"]
        WR["WalletRepository (contrato)"]
    end
    subgraph DAT["Datos"]
        IMR["InMemoryWalletRepository"]
    end
    subgraph ROOT["Composición e infraestructura"]
        APP["WalletApp<br/>RepositoryProvider → MultiBlocProvider"]
        FB["FirebaseBootstrap → FirebaseStatus"]
    end
    UI --> BB
    BB -->|"lee estado"| TC
    UI -->|"toggle()"| TC
    TC --> TS
    UI -->|"evento"| MB
    MB -->|"consulta contrato"| WR
    MB -->|"estado"| BB
    BB -->|"reconstruye"| UI
    UI -->|"privacidad"| PC
    IMR -.->|"implementa"| WR
    MB --> WS
    IMR --> WS
    APP -->|"inyecta"| MB
    APP -->|"crea"| IMR
    FB -->|"estado de conexión"| APP
```

## Regla de dependencia

```text
presentation  →  domain  ←  data
```

- `presentation` importa entidades, contratos de repositorio y estados.
- `data` implementa los contratos y depende de infraestructura (memoria,
  Firebase, HTTP).
- `domain` no importa `flutter/material.dart`, `firebase_core` ni `http`.

`WalletApp` es la raíz de composición: conoce la implementación de datos y la
inyecta como contrato. La pantalla solo envía eventos y usa un switch exhaustivo
para `Initial`, `Loading`, `Ready` y `Failure`. Firebase se inicializa al arrancar;
los movimientos siguen en memoria y no se leen ni escriben en Firebase.

## Flujo de movimientos

```mermaid
sequenceDiagram
    participant U as Usuario
    participant W as WalletHomePage
    participant B as MovementsBloc
    participant R as WalletRepository
    participant V as BlocBuilder
    U->>W: pulsa Ingreso
    W->>B: MovementAdded(movement)
    B->>R: addMovement(movement)
    R-->>B: WalletSummary con lista inmutable
    B-->>V: MovementsReady(summary)
    V-->>U: saldo y movimientos actualizados
```

Los totales se calculan en `WalletSummary`. `Movement` y `WalletSummary`
comparan por valor con Equatable; eliminar un id inexistente desde `Ready`
suprime una emisión equivalente. Solo el inicio, recarga o reintento emite
`Loading`; alta, baja y limpieza mantienen la lista durante la espera y terminan
en `Ready` o `Failure`. Desde el reto 3 se mantiene la lista también ante un fallo
de mutación utilizando el contenido válido conservado en el estado.

`BalanceCubit` queda como referencia de la Sesión 1 y conserva sus pruebas
unitarias; la aplicación ya utiliza exclusivamente `MovementsBloc` para los datos.

## Edición de movimientos (reto 1)

`MovementTile` abre `EditMovementDialog` con título y monto precargados. El
diálogo devuelve `movement.copyWith(...)` y la pantalla envía `MovementUpdated`.
El Bloc consulta `WalletRepository.updateMovement`, la implementación reemplaza
por id en la misma posición y devuelve un snapshot inmutable. `MovementsReady`
contiene el nuevo resumen; los totales siguen calculándose en `WalletSummary`.

El id no es editable y una actualización de id inexistente falla sin agregar
registros. Los controladores y la validación de entrada viven en el diálogo;
los cálculos, almacenamiento y actualización no se realizan en la pantalla.

## Guardado visible (reto 2)

El reto 2 añade `isSaving` y `copyWith` a `MovementsReady`. Durante un alta desde
`Ready`, el Bloc conserva el resumen y emite `Ready(isSaving: true)`; la interfaz
muestra progreso dentro de la misma lista. Al completar la operación se emite
el nuevo resumen con `isSaving: false`. Equatable incluye el indicador para
reconstruir al comenzar/terminar y suprimir estados equivalentes. Si falla,
se emite `Failure`, conservando el contenido desde el reto 3. La latencia opcional
`LATENCIA_MS` se configura en
`WalletApp`, sin modificar el contrato del repositorio ni el Bloc.

## Error con contexto y reintento (reto 3)

`MovementsFailure` contiene un mensaje estable y un `previousReady` opcional.
Antes de operar, el Bloc conserva el contenido válido con `isSaving: false`;
si hay un error lo adjunta al estado. La pantalla usa ese contenido para mantener
lista y saldo. Si no existe, muestra la vista de error inicial. No se guarda el
resumen en un campo del widget.

Un `BlocListener` escucha solo estados de fallo nuevos para mostrar el SnackBar;
`BlocBuilder` decide la vista mediante un switch exhaustivo. La acción Reintentar
envía `MovementsStarted` y recarga el resumen, sin repetir la escritura fallida.
Incluso si falla la recarga, se conserva el contexto anterior. `WalletApp` recibe
opcionalmente `WalletRepository` para probar todo el árbol con fallos controlados
sin Firebase ni red.

## Filtro por tipo (reto 4)

```mermaid
sequenceDiagram
    participant U as Usuario
    participant F as FilterChip
    participant B as MovementsBloc
    participant L as BlocSelector de la lista
    U->>F: selecciona Ingresos
    F->>B: MovementsFilterChanged(income)
    B-->>L: Ready.copyWith(filter: income)
    L-->>U: solo ingresos; saldo global conservado
```

El filtro vive en presentación como `MovementFilter`, dentro de `MovementsReady`;
el getter `visibleMovements` devuelve una lista inmutable y no altera
`WalletSummary`. El Bloc conserva el filtro al terminar operaciones, tomando la
selección más reciente incluso si cambió durante el guardado. Fuera de Ready
ignora el evento de filtro.

`_MovementsList` usa `BlocSelector`; el `buildWhen` del builder principal evita
reconstruir el resto del contenido cuando solo cambia el filtro. Por eso la
tarjeta de saldo mantiene su instancia, lo que se verifica en una prueba de
widget. El saldo siempre utiliza el resumen completo.

## Flujo del tema

```mermaid
sequenceDiagram
    participant U as Usuario
    participant W as WalletHomePage
    participant C as ThemeCubit
    participant B as BlocBuilder
    participant M as MaterialApp

    U->>W: pulsa icono de tema
    W->>C: toggle()
    C-->>C: emit(ThemeState(mode: dark))
    C-->>B: stream de estados
    B->>M: reconstruye con themeMode = dark
    M-->>U: interfaz en modo oscuro
```

## Estructura por funcionalidad

```text
features/
└── wallet/
    ├── domain/        # entidades y contratos
    ├── data/          # implementaciones (memoria, Firestore)
    └── presentation/  # blocs/movements, cubits, páginas y widgets
```

S3 añadió `features/auth/` con dominio, datos y presentación. S4 añadió
`features/settings/presentation/` para reutilizar las preferencias existentes
y `core/router/` para centralizar rutas, guardián y shell. No se ha implementado
una capa de transacciones remotas: los movimientos siguen en memoria.
