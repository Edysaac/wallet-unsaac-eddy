import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Recibe intenciones, consulta el contrato y emite estados sin conocer widgets.
class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  MovementsBloc({required this.repository, this.reactive = false})
    : super(const MovementsInitial()) {
    on<MovementsStarted>(_onStarted);
    on<MovementAdded>(_onAdded);
    on<MovementUpdated>(_onUpdated);
    on<MovementRemoved>(_onRemoved);
    on<MovementsCleared>(_onCleared);
    on<MovementsFilterChanged>(_onFilterChanged);
  }

  final WalletRepository repository;
  final bool reactive;
  bool _watching = false;

  static const loadFailureMessage = 'No se pudieron cargar los movimientos.';
  static const addFailureMessage = 'No se pudo registrar el movimiento.';
  static const updateFailureMessage = 'No se pudo actualizar el movimiento.';
  static const removeFailureMessage = 'No se pudo eliminar el movimiento.';
  static const clearFailureMessage = 'No se pudo vaciar el historial.';

  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) async {
    if (emit.isDone) return;
    final previousReady = _readyFrom(state);
    emit(const MovementsLoading());
    if (reactive && !_watching) {
      _watching = true;
      try {
        await emit.forEach<WalletSummary>(
          repository.watchSummary(),
          onData: (summary) {
            final current = state;
            return (current is MovementsReady
                    ? current
                    : previousReady ?? MovementsReady(summary))
                .copyWith(summary: summary);
          },
          onError: (_, _) => MovementsFailure(
            loadFailureMessage,
            previousReady: _readyFrom(state) ?? previousReady,
          ),
        );
      } finally {
        _watching = false;
      }
      return;
    }
    await _execute(
      emit,
      loadFailureMessage,
      repository.loadSummary,
      previousReady: previousReady,
    );
  }

  Future<void> _onAdded(
    MovementAdded event,
    Emitter<MovementsState> emit,
  ) async {
    if (emit.isDone) return;
    final current = _readyFrom(state);
    if (current != null) {
      emit(current.copyWith(isSaving: true));
    }
    await _execute(
      emit,
      addFailureMessage,
      () => repository.addMovement(event.movement),
    );
  }

  Future<void> _onRemoved(
    MovementRemoved event,
    Emitter<MovementsState> emit,
  ) => _execute(
    emit,
    removeFailureMessage,
    () => repository.removeMovement(event.movementId),
  );

  Future<void> _onUpdated(
    MovementUpdated event,
    Emitter<MovementsState> emit,
  ) => _execute(
    emit,
    updateFailureMessage,
    () => repository.updateMovement(event.movement),
  );

  Future<void> _onCleared(
    MovementsCleared event,
    Emitter<MovementsState> emit,
  ) => _execute(emit, clearFailureMessage, repository.clearMovements);

  void _onFilterChanged(
    MovementsFilterChanged event,
    Emitter<MovementsState> emit,
  ) {
    final current = state;
    if (current is MovementsReady) {
      emit(current.copyWith(filter: event.filter));
    }
  }

  /// Solo el inicio emite Loading: las mutaciones mantienen visible la lista.
  Future<void> _execute(
    Emitter<MovementsState> emit,
    String failureMessage,
    Future<WalletSummary> Function() operation, {
    MovementsReady? previousReady,
  }) async {
    if (emit.isDone) return;
    final retained = previousReady ?? _readyFrom(state);
    try {
      final summary = await operation();
      if (emit.isDone) return;
      // Lee el filtro más reciente: pudo cambiar durante el await del guardado.
      final current = _readyFrom(state) ?? retained ?? MovementsReady(summary);
      emit(current.copyWith(summary: summary, isSaving: false));
    } on Exception {
      if (emit.isDone) return;
      emit(
        MovementsFailure(
          failureMessage,
          previousReady: _readyFrom(state) ?? retained,
        ),
      );
    }
  }

  // El contexto del error pertenece al estado, nunca a una caché de la pantalla.
  MovementsReady? _readyFrom(MovementsState state) => switch (state) {
    MovementsReady() => state.copyWith(isSaving: false),
    MovementsFailure(:final previousReady) => previousReady,
    _ => null,
  };
}
