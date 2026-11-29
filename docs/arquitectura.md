# Arquitectura de Wallet UNSAAC — Sesión 2, taller y cuatro retos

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

Cuando la unidad avance, se agregarán `features/auth/` y
`features/transactions/` con la misma forma. La estructura no cambia: cambia el
contenido de cada capa.
