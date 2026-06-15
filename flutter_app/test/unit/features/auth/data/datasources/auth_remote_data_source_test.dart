import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/shared/auth/data/datasources/auth_remote_data_source.dart';
import 'package:flutter_app/features/shared/auth/domain/entities/user_role.dart';

// Minimal Dio fake — only intercepts the one request we configure.
class _FakeDio extends Fake implements Dio {
  final int statusCode;
  final dynamic data;
  final bool throwDio;

  _FakeDio({this.statusCode = 200, required this.data, this.throwDio = false});

  @override
  Future<Response<T>> post<T>(String path,
      {data,
      queryParameters,
      options,
      cancelToken,
      onSendProgress,
      onReceiveProgress}) async {
    if (throwDio) {
      throw DioException(
        requestOptions: RequestOptions(path: path),
        response: Response(
          requestOptions: RequestOptions(path: path),
          statusCode: statusCode,
          data: this.data,
        ),
        type: DioExceptionType.badResponse,
      );
    }
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: statusCode,
      data: this.data as T,
    );
  }
}

Map<String, dynamic> _tokenPayload({String role = 'USER'}) => {
      'accessToken': 'access-token',
      'refreshToken': 'refresh-token',
      'role': role,
    };

void main() {
  group('AuthRemoteDataSourceImpl.login', () {
    test('returns AuthTokenModel on 200', () async {
      final ds = AuthRemoteDataSourceImpl(
        dio: _FakeDio(data: _tokenPayload()),
      );

      final token = await ds.login('user@example.com', 'secret');

      expect(token.accessToken, 'access-token');
      expect(token.refreshToken, 'refresh-token');
      expect(token.role, UserRole.user);
    });

    test('throws NetworkFailure on DioException with error message', () async {
      final ds = AuthRemoteDataSourceImpl(
        dio: _FakeDio(
          statusCode: 401,
          data: {'error': 'Invalid credentials'},
          throwDio: true,
        ),
      );

      expect(
        () => ds.login('bad@example.com', 'wrong'),
        throwsA(isA<NetworkFailure>()
            .having((f) => f.message, 'message', 'Invalid credentials')),
      );
    });

    test('throws NetworkFailure with fallback message when no error field',
        () async {
      final ds = AuthRemoteDataSourceImpl(
        dio: _FakeDio(
            statusCode: 500, data: <String, dynamic>{}, throwDio: true),
      );

      expect(
        () => ds.login('user@example.com', 'secret'),
        throwsA(isA<NetworkFailure>()
            .having((f) => f.message, 'message', 'Login failed')),
      );
    });
  });

  group('AuthRemoteDataSourceImpl.loginWithGoogle', () {
    test('returns AuthTokenModel on 200', () async {
      final ds = AuthRemoteDataSourceImpl(
        dio: _FakeDio(data: _tokenPayload(role: 'OWNER')),
      );

      final token = await ds.loginWithGoogle('google-id-token');

      expect(token.accessToken, 'access-token');
      expect(token.role, UserRole.owner);
    });

    test('throws NetworkFailure on DioException', () async {
      final ds = AuthRemoteDataSourceImpl(
        dio: _FakeDio(
          statusCode: 401,
          data: {'error': 'Invalid or expired Google ID token'},
          throwDio: true,
        ),
      );

      expect(
        () => ds.loginWithGoogle('bad-token'),
        throwsA(isA<NetworkFailure>()),
      );
    });
  });

  group('AuthRemoteDataSourceImpl.refreshToken', () {
    test('returns new AuthTokenModel on 200', () async {
      final ds = AuthRemoteDataSourceImpl(
        dio: _FakeDio(data: _tokenPayload()),
      );

      final token = await ds.refreshToken('old-refresh-token');

      expect(token.accessToken, 'access-token');
      expect(token.refreshToken, 'refresh-token');
    });

    test('throws NetworkFailure when refresh token is invalid', () async {
      final ds = AuthRemoteDataSourceImpl(
        dio: _FakeDio(
          statusCode: 401,
          data: {'error': 'Invalid refresh token'},
          throwDio: true,
        ),
      );

      expect(
        () => ds.refreshToken('invalid-token'),
        throwsA(isA<NetworkFailure>()
            .having((f) => f.message, 'message', 'Invalid refresh token')),
      );
    });
  });

  group('AuthRemoteDataSourceImpl.revokeToken', () {
    test('completes without error on 200', () async {
      final ds = AuthRemoteDataSourceImpl(
        dio: _FakeDio(data: {'success': true}),
      );

      await expectLater(ds.revokeToken('refresh-token'), completes);
    });

    test('silently ignores server errors', () async {
      final ds = AuthRemoteDataSourceImpl(
        dio: _FakeDio(statusCode: 500, data: {}, throwDio: true),
      );

      await expectLater(ds.revokeToken('refresh-token'), completes);
    });
  });
}
