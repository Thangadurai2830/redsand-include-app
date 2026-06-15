import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/shared/auth/data/models/auth_token_model.dart';
import 'package:flutter_app/features/shared/auth/domain/entities/user_role.dart';
import 'package:flutter_app/features/shared/auth/presentation/bloc/login_bloc.dart';

import '../../../../../helpers/test_fakes.dart';

// ignore_for_file: prefer_const_constructors

void main() {
  test('submitting credentials emits loading then success', () async {
    final token = AuthTokenModel(
      accessToken: 'access',
      refreshToken: 'refresh',
      role: UserRole.owner,
      expiresAt: DateTime.parse('2030-01-01T00:00:00.000Z'),
    );
    final bloc = LoginBloc(
      login: FakeLoginUseCase(Right(token)),
      logout: FakeLogoutUseCase(const Right(null)),
      loginWithGoogle: FakeLoginWithGoogleUseCase(Right(token)),
    );

    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([
        const LoginLoading(LoginLoadingSource.password),
        const LoginSuccess(UserRole.owner),
      ]),
    );

    bloc.add(const LoginSubmitted(
      email: 'owner@example.com',
      password: 'secret',
    ));

    await expectation;
    await bloc.close();
  });

  test('wrong credentials emits loading then failure', () async {
    final bloc = LoginBloc(
      login: FakeLoginUseCase(const Left(NetworkFailure())),
      logout: FakeLogoutUseCase(const Right(null)),
      loginWithGoogle: FakeLoginWithGoogleUseCase(const Left(NetworkFailure())),
    );

    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([
        const LoginLoading(LoginLoadingSource.password),
        isA<LoginFailure>(),
      ]),
    );

    bloc.add(const LoginSubmitted(email: 'bad@example.com', password: 'wrong'));

    await expectation;
    await bloc.close();
  });
}
