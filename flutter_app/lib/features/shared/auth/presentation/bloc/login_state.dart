part of 'login_bloc.dart';

abstract class LoginState extends Equatable {
  const LoginState();
  @override
  List<Object> get props => [];
}

class LoginInitial extends LoginState {
  const LoginInitial();
}

enum LoginLoadingSource { password, otp, google, logout }

class LoginLoading extends LoginState {
  final LoginLoadingSource source;
  const LoginLoading(this.source);
  @override
  List<Object> get props => [source];
}

class LoginSuccess extends LoginState {
  final UserRole role;
  const LoginSuccess(this.role);
  @override
  List<Object> get props => [role];
}

class LoginFailure extends LoginState {
  final String message;
  const LoginFailure(this.message);
  @override
  List<Object> get props => [message];
}

class LogoutSuccess extends LoginState {
  const LogoutSuccess();
}

class LogoutFailure extends LoginState {
  final String message;
  const LogoutFailure(this.message);
  @override
  List<Object> get props => [message];
}
