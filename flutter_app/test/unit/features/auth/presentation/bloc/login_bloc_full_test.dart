import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/shared/auth/data/models/auth_token_model.dart';
import 'package:flutter_app/features/shared/auth/domain/entities/auth_token.dart';
import 'package:flutter_app/features/shared/auth/domain/entities/user_role.dart';
import 'package:flutter_app/features/shared/auth/presentation/bloc/login_bloc.dart';

import '../../../../../helpers/test_fakes.dart';

AuthTokenModel makeToken(UserRole role) => AuthTokenModel(
      accessToken: 'access',
      refreshToken: 'refresh',
      role: role,
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );

LoginBloc makeBloc({
  Either<Failure, AuthToken>? loginResult,
  Either<Failure, AuthToken>? googleResult,
  Either<Failure, void>? logoutResult,
}) {
  return LoginBloc(
    login: FakeLoginUseCase(loginResult ?? Right(makeToken(UserRole.user))),
    loginWithGoogle: FakeLoginWithGoogleUseCase(
        googleResult ?? Right(makeToken(UserRole.user))),
    logout: FakeLogoutUseCase(logoutResult ?? const Right(null)),
  );
}

void main() {
  group('LoginSubmitted', () {
    test('emits loading then success with correct role', () async {
      final bloc = makeBloc(loginResult: Right(makeToken(UserRole.seller)));

      bloc.add(
          const LoginSubmitted(email: 'user@example.com', password: 'pass'));

      await expectLater(
        bloc.stream,
        emitsInOrder([
          const LoginLoading(LoginLoadingSource.password),
          const LoginSuccess(UserRole.seller),
        ]),
      );

      await bloc.close();
    });

    test('emits loading then failure on NetworkFailure', () async {
      final bloc = makeBloc(
        loginResult: const Left(NetworkFailure(message: 'Invalid credentials')),
      );

      bloc.add(
          const LoginSubmitted(email: 'bad@example.com', password: 'wrong'));

      await expectLater(
        bloc.stream,
        emitsInOrder([
          const LoginLoading(LoginLoadingSource.password),
          const LoginFailure('Invalid credentials'),
        ]),
      );

      await bloc.close();
    });

    test('emits generic fallback message for non-network failure', () async {
      final bloc = makeBloc(loginResult: const Left(CacheFailure()));

      bloc.add(const LoginSubmitted(email: 'u@example.com', password: 'p'));

      await expectLater(
        bloc.stream,
        emitsInOrder([
          const LoginLoading(LoginLoadingSource.password),
          isA<LoginFailure>().having(
            (s) => s.message,
            'message',
            'Invalid credentials. Please try again.',
          ),
        ]),
      );

      await bloc.close();
    });

    test('passes selected role and emits success with that role', () async {
      final bloc = makeBloc(loginResult: Right(makeToken(UserRole.owner)));

      bloc.add(const LoginSubmitted(
        email: 'owner@example.com',
        password: 'pass',
        selectedRole: UserRole.owner,
      ));

      await expectLater(
        bloc.stream,
        emitsInOrder([
          const LoginLoading(LoginLoadingSource.password),
          const LoginSuccess(UserRole.owner),
        ]),
      );

      await bloc.close();
    });
  });

  group('LoginWithGoogleRequested', () {
    test('emits loading(google) then success', () async {
      final bloc = makeBloc(googleResult: Right(makeToken(UserRole.user)));

      bloc.add(const LoginWithGoogleRequested(idToken: 'google-id-token'));

      await expectLater(
        bloc.stream,
        emitsInOrder([
          const LoginLoading(LoginLoadingSource.google),
          const LoginSuccess(UserRole.user),
        ]),
      );

      await bloc.close();
    });

    test('emits loading(google) then failure on error', () async {
      final bloc = makeBloc(
        googleResult:
            const Left(NetworkFailure(message: 'Google sign-in failed')),
      );

      bloc.add(const LoginWithGoogleRequested(idToken: 'bad-token'));

      await expectLater(
        bloc.stream,
        emitsInOrder([
          const LoginLoading(LoginLoadingSource.google),
          const LoginFailure('Google sign-in failed'),
        ]),
      );

      await bloc.close();
    });
  });

  group('LogoutRequested', () {
    test('emits loading(logout) then LogoutSuccess', () async {
      final bloc = makeBloc(logoutResult: const Right(null));

      bloc.add(const LogoutRequested());

      await expectLater(
        bloc.stream,
        emitsInOrder([
          const LoginLoading(LoginLoadingSource.logout),
          const LogoutSuccess(),
        ]),
      );

      await bloc.close();
    });

    test('emits loading(logout) then LogoutFailure on error', () async {
      final bloc = makeBloc(logoutResult: const Left(NetworkFailure()));

      bloc.add(const LogoutRequested());

      await expectLater(
        bloc.stream,
        emitsInOrder([
          const LoginLoading(LoginLoadingSource.logout),
          isA<LogoutFailure>(),
        ]),
      );

      await bloc.close();
    });
  });
}
