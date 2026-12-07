import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';

/// Situaciones exclusivas del flujo, traducidas con un switch exhaustivo.
sealed class MovementsState extends Equatable {
  const MovementsState();

  @override
  List<Object?> get props => const [];
}

final class MovementsInitial extends MovementsState {
  const MovementsInitial();
}

final class MovementsLoading extends MovementsState {
  const MovementsLoading();
}

final class MovementsReady extends MovementsState {
  const MovementsReady(
    this.summary, {
    this.isSaving = false,
    this.filter = MovementFilter.all,
    this.query = '',
  });

  final WalletSummary summary;
  final bool isSaving;
  final MovementFilter filter;
  final String query;

  List<Movement> get visibleMovements {
    final term = query.trim().toLowerCase();
    return List<Movement>.unmodifiable(
      summary.movements.where((movement) {
        final matchesType = switch (filter) {
          MovementFilter.all => true,
          MovementFilter.income => movement.isIncome,
          MovementFilter.expense => !movement.isIncome,
        };
        return matchesType &&
            (term.isEmpty ||
                movement.title.toLowerCase().contains(term) ||
                movement.category.toLowerCase().contains(term));
      }),
    );
  }

  MovementsReady copyWith({
    WalletSummary? summary,
    bool? isSaving,
    MovementFilter? filter,
    String? query,
  }) => MovementsReady(
    summary ?? this.summary,
    isSaving: isSaving ?? this.isSaving,
    filter: filter ?? this.filter,
    query: query ?? this.query,
  );

  @override
  List<Object?> get props => [summary, isSaving, filter, query];
}

final class MovementsFailure extends MovementsState {
  const MovementsFailure(this.message, {this.previousReady});

  final String message;

  /// Último contenido válido; null si todavía no se pudo cargar ningún resumen.
  final MovementsReady? previousReady;

  @override
  List<Object?> get props => [message, previousReady];
}
