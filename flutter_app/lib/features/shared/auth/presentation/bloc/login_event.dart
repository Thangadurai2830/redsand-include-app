part of 'login_bloc.dart';

abstract class LoginEvent extends Equatable {
  const LoginEvent();
  @override
  List<Object?> get props => [];
}

class LoginSubmitted extends LoginEvent {
  final String email;
  final String password;
  final UserRole? selectedRole;
  final String? cfToken;
  const LoginSubmitted({
    required this.email,
    required this.password,
    this.selectedRole,
    this.cfToken,
  });
  @override
  List<Object?> get props => [email, password, selectedRole, cfToken];
}

class LoginWithGoogleRequested extends LoginEvent {
  final String idToken;
  const LoginWithGoogleRequested({required this.idToken});
  @override
  List<Object> get props => [idToken];
}

class LogoutRequested extends LoginEvent {
  const LogoutRequested();
}
