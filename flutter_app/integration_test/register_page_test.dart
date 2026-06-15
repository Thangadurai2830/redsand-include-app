import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter_app/core/di/injection_container.dart' as di;
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/shared/auth/domain/entities/auth_token.dart';
import 'package:flutter_app/features/shared/auth/domain/entities/user_role.dart';
import 'package:flutter_app/features/shared/register/domain/entities/register_user.dart';
import 'package:flutter_app/features/shared/register/domain/repositories/register_repository.dart';
import 'package:flutter_app/features/shared/register/domain/usecases/register_user_usecase.dart';
import 'package:flutter_app/features/shared/register/presentation/bloc/register_bloc.dart';
import 'package:flutter_app/features/shared/register/presentation/pages/register_page.dart';

class FakeRegisterRepository implements RegisterRepository {
  FakeRegisterRepository(this.result);

  final Either<Failure, AuthToken> result;

  @override
  Future<Either<Failure, AuthToken>> register(RegisterUser user) async {
    return Future.delayed(const Duration(milliseconds: 50), () => result);
  }
}

Future<void> _registerDependencies(Either<Failure, AuthToken> result) async {
  await di.sl.reset();
  di.sl.registerFactory<RegisterBloc>(
    () => RegisterBloc(
        registerUser: RegisterUserUsecase(FakeRegisterRepository(result))),
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('RegisterPage shows validation errors when form is empty',
      (tester) async {
    await _registerDependencies(
      Right(AuthToken(
        accessToken: 'token',
        refreshToken: 'refresh',
        role: UserRole.user,
        expiresAt: DateTime.utc(2099, 1, 1),
      )),
    );

    await tester.pumpWidget(const MaterialApp(home: RegisterPage()));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Full name is required'), findsOneWidget);
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Phone number is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
    expect(find.text('Please confirm your password'), findsOneWidget);
  });

  testWidgets(
      'RegisterPage navigates to admin dashboard on successful registration',
      (tester) async {
    await _registerDependencies(
      Right(AuthToken(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        role: UserRole.admin,
        expiresAt: DateTime.utc(2099, 1, 1),
      )),
    );

    await tester.pumpWidget(const MaterialApp(home: RegisterPage()));

    await tester.enterText(find.text('John Doe'), 'John Doe');
    await tester.enterText(find.text('you@example.com'), 'john@example.com');
    await tester.enterText(find.text('+1 (555) 000-0000'), '+15555550123');
    await tester.enterText(find.text('Create a password'), 'Password1!');
    await tester.enterText(find.text('Repeat your password'), 'Password1!');

    await tester.tap(find.text('Create Account'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Admin Dashboard'), findsOneWidget);
  });
}
