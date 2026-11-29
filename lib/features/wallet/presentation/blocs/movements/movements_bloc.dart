import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Recibe intenciones, consulta el contrato y emite estados sin conocer widgets.
class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  MovementsBloc({required this.repository}) : super(const MovementsInitial()) {
    on<MovementsStarted>(_onStarted);
    on<MovementAdded>(_onAdded);
    on<MovementUpdated>(_onUpdated);
    on<MovementRemoved>(_onRemoved);
    on<MovementsCleared>(_onCleared);
  }

  final WalletRepository repository;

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
    emit(const MovementsLoading());
    await _execute(emit, loadFailureMessage, repository.loadSummary);
  }

  Future<void> _onAdded(
    MovementAdded event,
    Emitter<MovementsState> emit,
  ) async {
    if (emit.isDone) return;
    final current = state;
    if (current is MovementsReady) {
      emit(current.copyWith(isSaving: true));
    }
    // El taller usa Failure al fallar. El reto 3 conservará también la lista.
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

  /// Solo el inicio emite Loading: las mutaciones mantienen visible la lista.
  Future<void> _execute(
    Emitter<MovementsState> emit,
    String failureMessage,
    Future<WalletSummary> Function() operation,
  ) async {
    if (emit.isDone) return;
    try {
      final summary = await operation();
      if (emit.isDone) return;
      emit(MovementsReady(summary));
    } on Exception {
      if (emit.isDone) return;
      emit(MovementsFailure(failureMessage));
    }
  }
}
