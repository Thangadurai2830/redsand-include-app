import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/shared/auth/data/models/auth_token_model.dart';
import 'package:flutter_app/features/shared/auth/domain/entities/user_role.dart';
import 'package:flutter_app/features/shared/register/data/models/register_request_model.dart';
import 'package:flutter_app/features/shared/register/data/repositories/register_repository_impl.dart';
import 'package:flutter_app/features/shared/register/data/datasources/register_remote_data_source.dart';
import 'package:flutter_app/features/shared/register/domain/entities/register_user.dart';

import '../../../../../helpers/test_fakes.dart';

class _FakeRegisterRemoteDataSource implements RegisterRemoteDataSource {
  AuthTokenModel? token;
  bool throwNetworkFailure = false;
  bool throwGeneric = false;

  @override
  Future<AuthTokenModel> register(RegisterRequestModel request) async {
    if (throwNetworkFailure) {
      throw const NetworkFailure(message: 'email already in use');
    }
    if (throwGeneric) throw Exception('Unexpected');
    if (token == null) throw const NetworkFailure();
    return token!;
  }
}

const _user = RegisterUser(
  fullName: 'Test User',
  email: 'test@example.com',
  phone: '+911234567890',
  password: 'password123',
);

AuthTokenModel _token() => AuthTokenModel(
      accessToken: 'access',
      refreshToken: 'refresh',
      role: UserRole.user,
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );

void main() {
  late _FakeRegisterRemoteDataSource remote;
  late FakeAuthLocalDataSource local;
  late RegisterRepositoryImpl repo;

  setUp(() {
    remote = _FakeRegisterRemoteDataSource();
    local = FakeAuthLocalDataSource();
    repo = RegisterRepositoryImpl(
      remoteDataSource: remote,
      localDataSource: local,
    );
  });

  test('stores token locally and returns it on success', () async {
    remote.token = _token();

    final result = await repo.register(_user);

    final token = result.fold((f) => fail('$f'), (t) => t);
    expect(token.accessToken, 'access');
    expect(local.token, isNotNull);
  });

  test('returns NetworkFailure when remote throws NetworkFailure', () async {
    remote.throwNetworkFailure = true;

    final result = await repo.register(_user);

    result.fold(
      (f) => expect(
          f,
          isA<NetworkFailure>()
              .having((f) => f.message, 'message', 'email already in use')),
      (_) => fail('Expected Left'),
    );
  });

  test('returns ParseFailure for unexpected exceptions', () async {
    remote.throwGeneric = true;

    final result = await repo.register(_user);

    result.fold(
      (f) => expect(f, isA<ParseFailure>()),
      (_) => fail('Expected Left'),
    );
  });

  test('returns ParseFailure when local save fails', () async {
    remote.token = _token();
    local.throwOnSave = true;

    final result = await repo.register(_user);

    result.fold(
      (f) => expect(f, isA<ParseFailure>()),
      (_) => fail('Expected Left'),
    );
  });
}
