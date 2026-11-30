import 'package:equatable/equatable.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class AuthSessionMessageDismissed extends AuthEvent {
  const AuthSessionMessageDismissed();
}

final class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested({required this.email, required this.password});
  final String email;
  final String password;
  @override
  List<Object?> get props => [email, password];
  // Evita que un BlocObserver imprima credenciales al registrar eventos.
  @override
  String toString() => 'AuthLoginRequested';
}

final class AuthRegisterRequested extends AuthEvent {
  const AuthRegisterRequested({required this.email, required this.password});
  final String email;
  final String password;
  @override
  List<Object?> get props => [email, password];
  @override
  String toString() => 'AuthRegisterRequested';
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

final class AuthDisplayNameUpdateRequested extends AuthEvent {
  const AuthDisplayNameUpdateRequested(this.name);
  final String name;
  @override
  List<Object?> get props => [name];
}

final class AuthPasswordResetRequested extends AuthEvent {
  const AuthPasswordResetRequested(this.email);
  final String email;
  @override
  List<Object?> get props => [email];
  @override
  String toString() => 'AuthPasswordResetRequested';
}
