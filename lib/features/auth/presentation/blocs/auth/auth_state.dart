import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';

sealed class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}

final class AuthInitial extends AuthState {
  const AuthInitial();
}

final class AuthLoading extends AuthState {
  const AuthLoading();
}

final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(
    this.user, {
    this.message,
    this.isUpdatingProfile = false,
  });
  final AuthUser user;
  final String? message;
  final bool isUpdatingProfile;
  @override
  List<Object?> get props => [user, message, isUpdatingProfile];
}

enum AuthSessionEndReason { signedOut, expired }

final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({this.message, this.sessionEndReason});
  final String? message;
  final AuthSessionEndReason? sessionEndReason;
  @override
  List<Object?> get props => [message, sessionEndReason];
}
