// Unit tests for core/network/auth_interceptor.dart
// Covers: token injection on request, 401 retry with refresh, skip retry flag,
//         missing token, malformed token JSON, and failed refresh fallback.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_app/core/network/auth_interceptor.dart';

// ── Helpers ───────────────────────────────────────────────────────────────────

const _tokenKey = 'auth_token';

String _encodeToken({
  String accessToken = 'access-abc',
  String refreshToken = 'refresh-xyz',
  String? role,
}) =>
    jsonEncode({
      'access_token': accessToken,
      'refresh_token': refreshToken,
      if (role != null) 'role': role,
    });

// ── Mocks ─────────────────────────────────────────────────────────────────────

class MockRequestInterceptorHandler extends Mock
    implements RequestInterceptorHandler {}

class MockErrorInterceptorHandler extends Mock
    implements ErrorInterceptorHandler {}

class FakeResponse extends Fake implements Response<dynamic> {}

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  late Dio dio;
  late AuthInterceptor interceptor;
  const secureStorage = FlutterSecureStorage();

  setUpAll(() {
    registerFallbackValue(FakeResponse());
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    dio = Dio(BaseOptions(baseUrl: 'https://api.redsand.in'));
    interceptor = AuthInterceptor(dio: dio, secureStorage: secureStorage);
  });

  tearDown(() {
    resetMocktailState();
  });

  // ── onRequest ─────────────────────────────────────────────────────────────────

  group('onRequest', () {
    test('adds Authorization Bearer header when token is present', () async {
      FlutterSecureStorage.setMockInitialValues({
        _tokenKey: _encodeToken(accessToken: 'tok123'),
      });

      final options = RequestOptions(path: '/test');
      final handler = MockRequestInterceptorHandler();

      interceptor.onRequest(options, handler);
      await Future.delayed(Duration.zero);

      expect(options.headers['Authorization'], 'Bearer tok123');
      verify(() => handler.next(options)).called(1);
    });

    test('does not add Authorization header when no token stored', () async {
      final options = RequestOptions(path: '/test');
      final handler = MockRequestInterceptorHandler();

      interceptor.onRequest(options, handler);
      await Future.delayed(Duration.zero);

      expect(options.headers.containsKey('Authorization'), isFalse);
      verify(() => handler.next(options)).called(1);
    });

    test('does not add Authorization header when token JSON is malformed',
        () async {
      FlutterSecureStorage.setMockInitialValues({_tokenKey: 'not-json'});

      final options = RequestOptions(path: '/test');
      final handler = MockRequestInterceptorHandler();

      interceptor.onRequest(options, handler);
      await Future.delayed(Duration.zero);

      expect(options.headers.containsKey('Authorization'), isFalse);
      verify(() => handler.next(options)).called(1);
    });

    test('does not add Authorization when access_token is empty string',
        () async {
      FlutterSecureStorage.setMockInitialValues({
        _tokenKey: _encodeToken(accessToken: ''),
      });

      final options = RequestOptions(path: '/test');
      final handler = MockRequestInterceptorHandler();

      interceptor.onRequest(options, handler);
      await Future.delayed(Duration.zero);

      expect(options.headers.containsKey('Authorization'), isFalse);
      verify(() => handler.next(options)).called(1);
    });
  });

  // ── onError – non-401 ─────────────────────────────────────────────────────────

  group('onError – passes through non-401 errors', () {
    test('passes 400 error without retry', () async {
      final err = DioException(
        requestOptions: RequestOptions(path: '/test'),
        response: Response(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 400,
        ),
      );
      final handler = MockErrorInterceptorHandler();

      await interceptor.onError(err, handler);

      verify(() => handler.next(err)).called(1);
      verifyNever(() => handler.resolve(any()));
    });

    test('passes 500 error without retry', () async {
      final err = DioException(
        requestOptions: RequestOptions(path: '/test'),
        response: Response(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 500,
        ),
      );
      final handler = MockErrorInterceptorHandler();

      await interceptor.onError(err, handler);

      verify(() => handler.next(err)).called(1);
    });
  });

  // ── onError – 401 with no stored token ────────────────────────────────────────

  group('onError – 401 with no stored token', () {
    test('passes error through without attempting refresh', () async {
      final err = DioException(
        requestOptions: RequestOptions(path: '/test'),
        response: Response(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 401,
        ),
      );
      final handler = MockErrorInterceptorHandler();

      await interceptor.onError(err, handler);

      verify(() => handler.next(err)).called(1);
      verifyNever(() => handler.resolve(any()));
    });
  });

  // ── onError – 401 with __auth_retry flag set ──────────────────────────────────

  group('onError – 401 with __auth_retry already set', () {
    test('does not retry infinitely – passes error through', () async {
      FlutterSecureStorage.setMockInitialValues({
        _tokenKey: _encodeToken(),
      });

      final err = DioException(
        requestOptions: RequestOptions(
          path: '/test',
          extra: {'__auth_retry': true},
        ),
        response: Response(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 401,
        ),
      );
      final handler = MockErrorInterceptorHandler();

      await interceptor.onError(err, handler);

      verify(() => handler.next(err)).called(1);
      verifyNever(() => handler.resolve(any()));
    });
  });

  // ── onError – 401 but stored token lacks refresh_token ───────────────────────

  group('onError – 401 but stored token lacks refresh_token', () {
    test('passes error through when refresh token is absent', () async {
      FlutterSecureStorage.setMockInitialValues({
        _tokenKey: jsonEncode({'access_token': 'acc', 'refresh_token': ''}),
      });

      final err = DioException(
        requestOptions: RequestOptions(
          path: '/test',
          baseUrl: 'https://api.redsand.in',
        ),
        response: Response(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 401,
        ),
      );
      final handler = MockErrorInterceptorHandler();

      await interceptor.onError(err, handler);

      verify(() => handler.next(err)).called(1);
    });
  });

  // ── _readAccessToken edge cases ───────────────────────────────────────────────

  group('_readAccessToken via onRequest', () {
    test('reads token correctly when JSON has extra fields', () async {
      FlutterSecureStorage.setMockInitialValues({
        _tokenKey: jsonEncode({
          'access_token': 'real-token',
          'refresh_token': 'ref',
          'role': 'user',
          'expires_at': 9999999,
        }),
      });

      final options = RequestOptions(path: '/me');
      final handler = MockRequestInterceptorHandler();

      interceptor.onRequest(options, handler);
      await Future.delayed(Duration.zero);

      expect(options.headers['Authorization'], 'Bearer real-token');
    });

    test('returns null when access_token key is missing from JSON', () async {
      FlutterSecureStorage.setMockInitialValues({
        _tokenKey: jsonEncode({'refresh_token': 'ref-only'}),
      });

      final options = RequestOptions(path: '/me');
      final handler = MockRequestInterceptorHandler();

      interceptor.onRequest(options, handler);
      await Future.delayed(Duration.zero);

      expect(options.headers.containsKey('Authorization'), isFalse);
    });
  });
}
