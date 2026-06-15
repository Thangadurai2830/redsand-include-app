import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/shared/auth/data/models/auth_token_model.dart';
import 'package:flutter_app/features/shared/auth/domain/entities/user_role.dart';
import 'package:flutter_app/features/shared/auth/domain/usecases/check_auth_status.dart';

import '../../../../../helpers/test_fakes.dart';

AuthTokenModel _token({bool expired = false, UserRole role = UserRole.user}) {
  return AuthTokenModel(
    accessToken: 'access',
    refreshToken: 'refresh',
    role: role,
    expiresAt: expired
        ? DateTime.now().subtract(const Duration(hours: 1))
        : DateTime.now().add(const Duration(hours: 1)),
  );
}

void main() {
  late FakeAuthRepository repository;
  late CheckAuthStatus usecase;

  setUp(() {
    repository = FakeAuthRepository();
    usecase = CheckAuthStatus(repository);
  });

  test('returns unauthenticated when no token stored', () async {
    repository.storedToken = null;

    final result = await usecase(const NoParams());

    result.fold(
      (f) => fail('Expected Right, got $f'),
      (status) {
        expect(status.isAuthenticated, false);
        expect(status.role, isNull);
      },
    );
  });

  test('returns authenticated with role when token is valid', () async {
    repository.storedToken = _token(role: UserRole.owner);

    final result = await usecase(const NoParams());

    result.fold(
      (f) => fail('Expected Right, got $f'),
      (status) {
        expect(status.isAuthenticated, true);
        expect(status.role, UserRole.owner);
      },
    );
  });

  test(
      'refreshes and returns authenticated when token is expired and refresh succeeds',
      () async {
    repository.storedToken = _token(expired: true, role: UserRole.user);
    repository.refreshedToken = _token(role: UserRole.user);

    final result = await usecase(const NoParams());

    result.fold(
      (f) => fail('Expected Right, got $f'),
      (status) {
        expect(status.isAuthenticated, true);
        expect(status.role, UserRole.user);
      },
    );
  });

  test(
      'clears token and returns unauthenticated when expired and refresh fails',
      () async {
    repository.storedToken = _token(expired: true);
    repository.throwOnRefreshToken = true;

    final result = await usecase(const NoParams());

    result.fold(
      (f) => fail('Expected Right, got $f'),
      (status) {
        expect(status.isAuthenticated, false);
        expect(repository.storedToken, isNull);
      },
    );
  });

  test('propagates cache failure from getStoredToken', () async {
    repository.throwOnGetStoredToken = true;

    final result = await usecase(const NoParams());

    result.fold(
      (f) => expect(f, isA<CacheFailure>()),
      (_) => fail('Expected Left'),
    );
  });
}
