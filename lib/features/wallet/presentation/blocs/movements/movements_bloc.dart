import 'dart:async';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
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
    on<MovementAdded>((event, emit) => _serialize(() => _onAdded(event, emit)));
    on<MovementUpdated>(
      (event, emit) => _serialize(() => _onUpdated(event, emit)),
    );
    on<MovementRemoved>(
      (event, emit) => _serialize(() => _onRemoved(event, emit)),
    );
    on<MovementsCleared>(
      (event, emit) => _serialize(() => _onCleared(event, emit)),
    );
    on<MovementsFilterChanged>(_onFilterChanged);
    on<MovementsSearchChanged>((event, emit) {
      final current = _readyFrom(state);
      if (current != null) emit(current.copyWith(query: event.query));
    });
  }

  final WalletRepository repository;
  final bool reactive;
  bool _watching = false;
  Movement? _pendingUpdate;
  WalletSummary? _confirmed;
  Future<void> _writeTail = Future.value();

  Future<void> _serialize(Future<void> Function() action) async {
    final previous = _writeTail;
    final completion = Completer<void>();
    _writeTail = completion.future;
    await previous;
    try {
      await action();
    } finally {
      completion.complete();
    }
  }

  WalletSummary _overlay(WalletSummary summary) {
    final pending = _pendingUpdate;
    if (pending == null) return summary;
    return WalletSummary(
      movements: List.unmodifiable(
        summary.movements.map(
          (movement) => movement.id == pending.id ? pending : movement,
        ),
      ),
    );
  }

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
            _confirmed = summary;
            final current = state;
            return (current is MovementsReady
                    ? current
                    : previousReady ?? MovementsReady(summary))
                .copyWith(
                  summary: _overlay(summary),
                  isSaving: _pendingUpdate != null,
                );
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
  ) async {
    if (emit.isDone) return;
    final before = _readyFrom(state);
    if (before == null ||
        !before.summary.movements.any((m) => m.id == event.movement.id)) {
      await _execute(
        emit,
        updateFailureMessage,
        () => repository.updateMovement(event.movement),
      );
      return;
    }
    if (before.summary.movements.any((m) => m == event.movement)) return;
    _confirmed = before.summary;
    _pendingUpdate = event.movement;
    emit(before.copyWith(summary: _overlay(before.summary), isSaving: true));
    try {
      final summary = await repository.updateMovement(event.movement);
      _confirmed = summary;
      _pendingUpdate = null;
      if (emit.isDone) return;
      emit(
        (_readyFrom(state) ?? before).copyWith(
          summary: summary,
          isSaving: false,
        ),
      );
    } catch (_) {
      _pendingUpdate = null;
      if (emit.isDone) return;
      final rollback = (_readyFrom(state) ?? before).copyWith(
        summary: _confirmed ?? before.summary,
        isSaving: false,
      );
      emit(MovementsFailure(updateFailureMessage, previousReady: rollback));
    }
  }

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
