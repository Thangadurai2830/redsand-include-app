// Integration tests for the core layer wired together.
// Covers the realistic boot sequence:
//   AppConfig → ApiClient (with AuthInterceptor) → ThemeCubit → SocketBloc
// All network I/O is avoided; we verify that the pieces compose correctly
// with mocked storage and real Dio instances.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_app/core/bloc/socket_bloc.dart';
import 'package:flutter_app/core/config/app_config.dart';
import 'package:flutter_app/core/error/error_handler.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/network/api_client.dart';
import 'package:flutter_app/core/network/auth_interceptor.dart';
import 'package:flutter_app/core/services/upload_service.dart';
import 'package:flutter_app/core/theme/theme_cubit.dart';

// ── Helpers ───────────────────────────────────────────────────────────────────

const _tokenKey = 'auth_token';
const _featuresKey = 'app_features';

DioException makeDioException({int? statusCode, dynamic body, String? msg}) =>
    DioException(
      requestOptions: RequestOptions(path: '/test'),
      response: statusCode == null
          ? null
          : Response(
              requestOptions: RequestOptions(path: '/test'),
              statusCode: statusCode,
              data: body,
            ),
      message: msg,
    );

void main() {
  // ── 1. Config resolves correctly ──────────────────────────────────────────────

  group('AppConfig resolution', () {
    test('apiBaseUrl is non-empty', () {
      expect(AppConfig.apiBaseUrl, isNotEmpty);
    });

    test('socketUrl is non-empty', () {
      expect(AppConfig.socketUrl, isNotEmpty);
    });
  });

  // ── 2. ApiClient + AuthInterceptor wired together ─────────────────────────────

  group('ApiClient with AuthInterceptor – token injection', () {
    const secureStorage = FlutterSecureStorage();

    setUp(() {
      FlutterSecureStorage.setMockInitialValues({
        _tokenKey: jsonEncode({
          'access_token': 'integration-access-token',
          'refresh_token': 'integration-refresh-token',
        }),
      });
    });

    test('Dio instance uses the correct baseUrl from AppConfig', () {
      final dio = ApiClient.create(secureStorage: secureStorage);
      expect(dio.options.baseUrl, AppConfig.apiBaseUrl);
    });

    test('AuthInterceptor is present in interceptors', () {
      final dio = ApiClient.create(secureStorage: secureStorage);
      final authInterceptor =
          dio.interceptors.whereType<AuthInterceptor>().first;
      expect(authInterceptor, isA<AuthInterceptor>());
    });
  });

  // ── 3. ThemeCubit loaded from SharedPreferences ───────────────────────────────

  group('ThemeCubit boot from prefs', () {
    test('starts in dark mode when prefs say so', () async {
      SharedPreferences.setMockInitialValues({
        _featuresKey: jsonEncode([
          {'id': 'dark_mode', 'isEnabled': true},
        ]),
      });
      final prefs = await SharedPreferences.getInstance();
      final cubit = ThemeCubit(sharedPreferences: prefs);

      expect(cubit.state, isTrue);
      await cubit.close();
    });

    test('starts in light mode when prefs say so', () async {
      SharedPreferences.setMockInitialValues({
        _featuresKey: jsonEncode([
          {'id': 'dark_mode', 'isEnabled': false},
        ]),
      });
      final prefs = await SharedPreferences.getInstance();
      final cubit = ThemeCubit(sharedPreferences: prefs);

      expect(cubit.state, isFalse);
      await cubit.close();
    });

    test('toggling via setDarkMode reflects instantly', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cubit = ThemeCubit(sharedPreferences: prefs);

      cubit.setDarkMode(true);
      expect(cubit.state, isTrue);

      cubit.setDarkMode(false);
      expect(cubit.state, isFalse);

      await cubit.close();
    });
  });

  // ── 4. SocketBloc lifecycle (no network) ─────────────────────────────────────

  group('SocketBloc lifecycle', () {
    test('starts in SocketInitial and transitions to SocketDisconnected',
        () async {
      final bloc = SocketBloc(baseUrl: AppConfig.socketUrl);

      expect(bloc.state, isA<SocketInitial>());

      bloc.add(const SocketDisconnect());
      await Future.delayed(const Duration(milliseconds: 50));

      expect(bloc.state, isA<SocketDisconnected>());
      await bloc.close();
    });

    test('close() on fresh bloc does not throw', () async {
      final bloc = SocketBloc(baseUrl: AppConfig.socketUrl);
      await expectLater(bloc.close(), completes);
    });
  });

  // ── 5. UploadService wired with ApiClient Dio ─────────────────────────────────

  group('UploadService construction', () {
    test('UploadService accepts the ApiClient Dio instance', () {
      FlutterSecureStorage.setMockInitialValues({});
      const secureStorage = FlutterSecureStorage();
      final dio = ApiClient.create(secureStorage: secureStorage);
      final uploadSvc = UploadService(dio: dio);

      expect(uploadSvc, isA<UploadService>());
    });
  });

  // ── 6. Error layer – dioFailure integrates with Failure hierarchy ─────────────

  group('Error layer integration', () {
    test('dioFailure returns a NetworkFailure (subtype of Failure)', () {
      final f = dioFailure(
        makeDioException(
            statusCode: 503, body: {'error': 'Service unavailable'}),
      );
      expect(f, isA<Failure>());
      expect(f, isA<NetworkFailure>());
      expect(f.message, 'Service unavailable');
    });

    test('parseFailure returns a ParseFailure (subtype of Failure)', () {
      final f = parseFailure(const FormatException('bad json'));
      expect(f, isA<Failure>());
      expect(f, isA<ParseFailure>());
    });
  });
}
