import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../../core/error/failures.dart';
import '../../domain/entities/user_role.dart';
import '../../domain/usecases/login.dart';
import '../../domain/usecases/logout.dart';
import '../../../../../core/usecases/usecase.dart';
import '../../domain/usecases/login_with_google.dart';
part 'login_event.dart';
part 'login_state.dart';

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  final Login login;
  final Logout logout;
  final LoginWithGoogle loginWithGoogle;

  LoginBloc({
    required this.login,
    required this.logout,
    required this.loginWithGoogle,
  }) : super(const LoginInitial()) {
    on<LoginSubmitted>(_onLoginSubmitted);
    on<LoginWithGoogleRequested>(_onLoginWithGoogleRequested);
    on<LogoutRequested>(_onLogoutRequested);
  }

  Future<void> _onLoginSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    emit(const LoginLoading(LoginLoadingSource.password));
    final result = await login(
      LoginParams(
        username: event.email,
        password: event.password,
        role: event.selectedRole,
        cfToken: event.cfToken,
      ),
    );
    result.fold(
      (f) => emit(LoginFailure(
          _messageFor(f, 'Invalid credentials. Please try again.'))),
      (token) => emit(LoginSuccess(token.role)),
    );
  }

  Future<void> _onLoginWithGoogleRequested(
    LoginWithGoogleRequested event,
    Emitter<LoginState> emit,
  ) async {
    emit(const LoginLoading(LoginLoadingSource.google));
    final result = await loginWithGoogle(event.idToken);
    result.fold(
      (f) => emit(LoginFailure(
          _messageFor(f, 'Google sign-in failed. Please try again.'))),
      (token) => emit(LoginSuccess(token.role)),
    );
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<LoginState> emit,
  ) async {
    emit(const LoginLoading(LoginLoadingSource.logout));
    final result = await logout(const NoParams());
    result.fold(
      (_) => emit(const LogoutFailure('Logout failed. Please try again.')),
      (_) => emit(const LogoutSuccess()),
    );
  }

  String _messageFor(Failure failure, String fallback) {
    if (failure is NetworkFailure && failure.message != 'Network error') {
      return failure.message;
    }
    return fallback;
  }
}
