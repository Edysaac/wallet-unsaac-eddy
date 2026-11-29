import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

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
  const MovementsReady(this.summary, {this.isSaving = false});

  final WalletSummary summary;
  final bool isSaving;

  MovementsReady copyWith({WalletSummary? summary, bool? isSaving}) =>
      MovementsReady(
        summary ?? this.summary,
        isSaving: isSaving ?? this.isSaving,
      );

  @override
  List<Object?> get props => [summary, isSaving];
}

final class MovementsFailure extends MovementsState {
  const MovementsFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
