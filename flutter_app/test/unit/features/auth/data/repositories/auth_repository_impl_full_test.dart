import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/shared/auth/data/models/auth_token_model.dart';
import 'package:flutter_app/features/shared/auth/data/repositories/auth_repository_impl.dart';
import 'package:flutter_app/features/shared/auth/domain/entities/user_role.dart';

import '../../../../../helpers/test_fakes.dart';

AuthTokenModel _token({UserRole role = UserRole.user}) => AuthTokenModel(
      accessToken: 'access',
      refreshToken: 'refresh',
      role: role,
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );

void main() {
  late FakeAuthLocalDataSource local;
  late FakeAuthRemoteDataSource remote;
  late AuthRepositoryImpl repo;

  setUp(() {
    local = FakeAuthLocalDataSource();
    remote = FakeAuthRemoteDataSource();
    repo = AuthRepositoryImpl(localDataSource: local, remoteDataSource: remote);
  });

  group('loginWithGoogle', () {
    test('stores token and returns it on success', () async {
      remote.googleToken = _token(role: UserRole.owner);

      final result = await repo.loginWithGoogle('google-id-token');

      final token = result.fold((f) => fail('$f'), (t) => t);
      expect(token.role, UserRole.owner);
      expect(local.token, isNotNull);
    });

    test('returns NetworkFailure when google login throws', () async {
      remote.throwOnGoogle = true;

      final result = await repo.loginWithGoogle('bad-token');

      result.fold(
        (f) => expect(f, isA<NetworkFailure>()),
        (_) => fail('Expected Left'),
      );
    });

    test('returns CacheFailure when local save fails', () async {
      remote.googleToken = _token();
      local.throwOnSave = true;

      final result = await repo.loginWithGoogle('token');

      result.fold(
        (f) => expect(f, isA<CacheFailure>()),
        (_) => fail('Expected Left'),
      );
    });
  });

  group('refreshToken', () {
    test('stores refreshed token and returns it on success', () async {
      final newToken = _token(role: UserRole.seller);
      // Override refreshToken to return newToken in FakeAuthRemoteDataSource
      // via a custom subclass here.
      final customRemote = _RefreshableRemote(newToken);
      repo = AuthRepositoryImpl(
          localDataSource: local, remoteDataSource: customRemote);

      final result = await repo.refreshToken('old-refresh');

      final token = result.fold((f) => fail('$f'), (t) => t);
      expect(token.role, UserRole.seller);
      expect(local.token?.role, UserRole.seller);
    });

    test('returns NetworkFailure when refresh throws', () async {
      final result = await repo.refreshToken('bad-refresh');

      result.fold(
        (f) => expect(f, isA<NetworkFailure>()),
        (_) => fail('Expected Left'),
      );
    });
  });

  group('revokeToken', () {
    test('calls revokeToken on remote with stored refresh token', () async {
      local.token = _token();
      final trackingRemote = _TrackingRemote();
      repo = AuthRepositoryImpl(
          localDataSource: local, remoteDataSource: trackingRemote);

      final result = await repo.revokeToken();

      expect(result.isRight(), true);
      expect(trackingRemote.revokedToken, 'refresh');
    });

    test('succeeds even when no token is stored', () async {
      local.token = null;

      final result = await repo.revokeToken();

      expect(result.isRight(), true);
    });
  });

  group('getStoredToken', () {
    test('returns null when nothing stored', () async {
      final result = await repo.getStoredToken();
      expect(result.fold((f) => null, (t) => t), isNull);
    });

    test('returns stored token', () async {
      local.token = _token(role: UserRole.admin);

      final result = await repo.getStoredToken();
      final token = result.fold((f) => fail('$f'), (t) => t);
      expect(token?.role, UserRole.admin);
    });
  });

  group('clearToken', () {
    test('removes token from local storage', () async {
      local.token = _token();

      await repo.clearToken();

      expect(local.token, isNull);
    });

    test('returns CacheFailure when delete throws', () async {
      local.throwOnDelete = true;

      final result = await repo.clearToken();

      result.fold(
        (f) => expect(f, isA<CacheFailure>()),
        (_) => fail('Expected Left'),
      );
    });
  });
}

// Minimal helper — only overrides refreshToken to return a real token.
class _RefreshableRemote extends FakeAuthRemoteDataSource {
  final AuthTokenModel token;
  _RefreshableRemote(this.token);

  @override
  Future<AuthTokenModel> refreshToken(String refreshToken) async => token;
}

// Tracks the refresh token passed to revokeToken.
class _TrackingRemote extends FakeAuthRemoteDataSource {
  String? revokedToken;

  @override
  Future<void> revokeToken(String refreshToken) async {
    revokedToken = refreshToken;
  }
}
