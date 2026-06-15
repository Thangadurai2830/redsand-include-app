import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';
import '../router/app_router.dart';
import '../services/push_notification_service.dart';
import 'auth_interceptor.dart';

class ApiClient {
  static String get baseUrl => AppConfig.apiBaseUrl;

  static Dio create({required FlutterSecureStorage secureStorage}) {
    final dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': 'true',
      },
    ));

    dio.interceptors.addAll([
      AuthInterceptor(
        dio: dio,
        secureStorage: secureStorage,
        onSessionExpired: _navigateToLogin,
      ),
      if (kDebugMode)
        LogInterceptor(
          requestBody: true,
          responseBody: true,
          logPrint: (msg) => debugPrint(msg.toString()),
        ),
    ]);

    return dio;
  }

  /// Navigates the user to the login screen when the session is unrecoverable.
  static void _navigateToLogin() {
    final nav = PushNotificationService.navigatorKey.currentState;
    if (nav == null) return;
    nav.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }
}
