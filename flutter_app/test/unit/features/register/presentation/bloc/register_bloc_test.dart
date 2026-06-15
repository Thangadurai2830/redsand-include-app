import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/shared/auth/domain/entities/auth_token.dart';
import 'package:flutter_app/features/shared/auth/domain/entities/user_role.dart';
import 'package:flutter_app/features/shared/register/domain/entities/register_user.dart';
import 'package:flutter_app/features/shared/register/domain/repositories/register_repository.dart';
import 'package:flutter_app/features/shared/register/domain/usecases/register_user_usecase.dart';
import 'package:flutter_app/features/shared/register/presentation/bloc/register_bloc.dart';
import 'package:flutter_app/features/shared/register/presentation/bloc/register_event.dart';
import 'package:flutter_app/features/shared/register/presentation/bloc/register_state.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeRegisterRepository implements RegisterRepository {
  FakeRegisterRepository(this.result);

  final Either<Failure, AuthToken> result;
  RegisterUser? receivedParams;

  @override
  Future<Either<Failure, AuthToken>> register(RegisterUser user) async {
    receivedParams = user;
    return result;
  }
}

void main() {
  late FakeRegisterRepository fakeRegisterRepository;
  late RegisterBloc bloc;

  const testUser = RegisterUser(
    fullName: 'John Doe',
    email: 'john@example.com',
    phone: '+15555550123',
    password: 'Password1!',
  );

  final testToken = AuthToken(
    accessToken: 'access-token',
    refreshToken: 'refresh-token',
    role: UserRole.user,
    expiresAt: DateTime.utc(2099, 1, 1),
  );

  setUp(() {
    fakeRegisterRepository = FakeRegisterRepository(Right(testToken));
    bloc =
        RegisterBloc(registerUser: RegisterUserUsecase(fakeRegisterRepository));
  });

  tearDown(() async {
    await bloc.close();
  });

  test('initial state is RegisterInitial', () {
    expect(bloc.state, isA<RegisterInitial>());
  });

  test('emits RegisterLoading then RegisterSuccess on successful registration',
      () async {
    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([
        isA<RegisterLoading>(),
        predicate<RegisterState>((state) {
          return state is RegisterSuccess && state.role == UserRole.user;
        }),
      ]),
    );

    bloc.add(RegisterSubmitted(
      fullName: testUser.fullName,
      email: testUser.email,
      phone: testUser.phone,
      password: testUser.password,
    ));

    await expectation;
    expect(fakeRegisterRepository.receivedParams, testUser);
  });

  test('emits RegisterLoading then RegisterFailure on network error', () async {
    fakeRegisterRepository = FakeRegisterRepository(
      const Left(NetworkFailure(message: 'No internet connection')),
    );
    bloc =
        RegisterBloc(registerUser: RegisterUserUsecase(fakeRegisterRepository));

    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([
        isA<RegisterLoading>(),
        predicate<RegisterState>((state) {
          return state is RegisterFailure &&
              state.message == 'No internet connection';
        }),
      ]),
    );

    bloc.add(RegisterSubmitted(
      fullName: testUser.fullName,
      email: testUser.email,
      phone: testUser.phone,
      password: testUser.password,
    ));

    await expectation;
  });

  test('emits RegisterLoading then generic RegisterFailure on unknown error',
      () async {
    fakeRegisterRepository = FakeRegisterRepository(
      const Left(CacheFailure()),
    );
    bloc =
        RegisterBloc(registerUser: RegisterUserUsecase(fakeRegisterRepository));

    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([
        isA<RegisterLoading>(),
        predicate<RegisterState>((state) {
          return state is RegisterFailure &&
              state.message == 'Registration failed. Please try again.';
        }),
      ]),
    );

    bloc.add(RegisterSubmitted(
      fullName: testUser.fullName,
      email: testUser.email,
      phone: testUser.phone,
      password: testUser.password,
    ));

    await expectation;
  });
}
