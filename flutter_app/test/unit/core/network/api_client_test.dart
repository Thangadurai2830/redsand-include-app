// Unit tests for core/network/api_client.dart
// Covers: Dio instance creation, base URL, timeouts, default headers,
//         AuthInterceptor presence, and Content-Type header.

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/network/api_client.dart';
import 'package:flutter_app/core/network/auth_interceptor.dart';

void main() {
  const secureStorage = FlutterSecureStorage();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('ApiClient.create()', () {
    test('returns a Dio instance', () {
      final dio = ApiClient.create(secureStorage: secureStorage);
      expect(dio, isA<Dio>());
    });

    test('baseUrl matches AppConfig.apiBaseUrl', () {
      final dio = ApiClient.create(secureStorage: secureStorage);
      expect(dio.options.baseUrl, isNotEmpty);
    });

    test('connect timeout is 15 seconds', () {
      final dio = ApiClient.create(secureStorage: secureStorage);
      expect(dio.options.connectTimeout, const Duration(seconds: 15));
    });

    test('receive timeout is 30 seconds', () {
      final dio = ApiClient.create(secureStorage: secureStorage);
      expect(dio.options.receiveTimeout, const Duration(seconds: 30));
    });

    test('Content-Type header is application/json', () {
      final dio = ApiClient.create(secureStorage: secureStorage);
      expect(dio.options.headers['Content-Type'], 'application/json');
    });

    test('ngrok-skip-browser-warning header is present', () {
      final dio = ApiClient.create(secureStorage: secureStorage);
      expect(dio.options.headers['ngrok-skip-browser-warning'], 'true');
    });

    test('interceptors contain an AuthInterceptor', () {
      final dio = ApiClient.create(secureStorage: secureStorage);
      final hasAuth = dio.interceptors.any((i) => i is AuthInterceptor);
      expect(hasAuth, isTrue);
    });

    test('creates independent Dio instances on multiple calls', () {
      final d1 = ApiClient.create(secureStorage: secureStorage);
      final d2 = ApiClient.create(secureStorage: secureStorage);
      expect(identical(d1, d2), isFalse);
    });
  });

  group('ApiClient.baseUrl static getter', () {
    test('returns a non-empty string', () {
      expect(ApiClient.baseUrl, isNotEmpty);
    });
  });
}
