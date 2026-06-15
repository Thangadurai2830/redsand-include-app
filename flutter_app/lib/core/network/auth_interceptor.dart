import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// How many seconds before expiry to proactively refresh (1 min buffer).
const _kRefreshBufferSeconds = 60;

class _RefreshFailedError {
  final Object cause;
  const _RefreshFailedError(this.cause);
}

class AuthInterceptor extends Interceptor {
  static const _tokenKey = 'auth_token';

  final Dio dio;
  final FlutterSecureStorage secureStorage;

  /// Called when refresh fails and the user must re-authenticate.
  /// Wire this to a navigator key or auth event stream to force logout.
  final VoidCallback? onSessionExpired;

  Future<void>? _refreshing;
  bool _sessionExpired = false;

  AuthInterceptor({
    required this.dio,
    required this.secureStorage,
    this.onSessionExpired,
  });

  @override
  Future<void> onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    // Skip auth header for the refresh endpoint itself to avoid infinite loop.
    if (options.path.contains('/api/auth/refresh')) {
      handler.next(options);
      return;
    }

    // Proactively refresh if the token is expired or about to expire.
    // _refreshing is checked synchronously (no await before the ??= assignment)
    // so concurrent onRequest calls all join the same in-flight refresh future.
    if (!_sessionExpired && _refreshing == null) {
      final needsRefresh = await _isTokenExpiredOrExpiringSoon();
      if (needsRefresh && _refreshing == null) {
        // Still null after the await — this coroutine is the initiator.
        _refreshing = _doRefresh(options.baseUrl);
      }
    }

    if (_refreshing != null) {
      try {
        await _refreshing;
        _refreshing = null;
        debugPrint('[AuthInterceptor] proactive refresh done before ${options.path}');
      } on _RefreshFailedError {
        _refreshing = null;
        _sessionExpired = true;
        await secureStorage.delete(key: _tokenKey);
        onSessionExpired?.call();
        handler.reject(
          DioException(
            requestOptions: options,
            type: DioExceptionType.badResponse,
            message: 'Session expired',
          ),
        );
        return;
      } catch (_) {
        _refreshing = null;
        // Refresh failed transiently — try the request anyway with existing token.
      }
    }

    final token = await _readAccessToken();
    if (token != null) {
      _sessionExpired = false;
      options.headers['Authorization'] = 'Bearer $token';
      debugPrint('[AuthInterceptor] token attached: ${token.substring(0, 12)}...');
    } else if (!_sessionExpired) {
      debugPrint('[AuthInterceptor] no token in storage — request sent unauthenticated');
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
      DioException err, ErrorInterceptorHandler handler) async {
    final statusCode = err.response?.statusCode;
    final options = err.requestOptions;

    // Session already invalidated — pass all subsequent errors through without
    // attempting another refresh or touching storage.
    if (_sessionExpired) {
      handler.next(err);
      return;
    }

    final hasStoredToken = await secureStorage.read(key: _tokenKey) != null;
    if (statusCode != 401 ||
        options.extra['__auth_retry'] == true ||
        !hasStoredToken) {
      handler.next(err);
      return;
    }

    try {
      // All concurrent 401s share one refresh call — only the first fires it,
      // the rest await the same future. Capture the future so we can detect
      // whether THIS call is the initiator (and therefore responsible for
      // clearing _refreshing when done).
      final isInitiator = _refreshing == null;
      _refreshing ??= _doRefresh(options.baseUrl);
      final pendingRefresh = _refreshing!;
      await pendingRefresh;
      if (isInitiator) _refreshing = null;

      final accessToken = await _readAccessToken();
      if (accessToken == null) {
        debugPrint('[AuthInterceptor] refresh succeeded but no token in storage — giving up on ${options.path}');
        handler.next(err);
        return;
      }

      debugPrint('[AuthInterceptor] retrying ${options.path} with refreshed token ${accessToken.substring(0, 12)}...');

      // Merge: keep all original headers, just replace Authorization.
      final retryOptions = options.copyWith(
        extra: {...options.extra, '__auth_retry': true},
        headers: {
          ...options.headers,
          'Authorization': 'Bearer $accessToken',
        },
        data: options.data,
      );

      final response = await dio.fetch(retryOptions);
      handler.resolve(response);
    } on _RefreshFailedError catch (e) {
      // Refresh itself was rejected by the server (401/403) — session is truly
      // unrecoverable. Clear the stored token and redirect to login.
      _refreshing = null;
      _sessionExpired = true;
      debugPrint('[AuthInterceptor] refresh rejected for ${options.path}: ${e.cause}');
      await secureStorage.delete(key: _tokenKey);
      onSessionExpired?.call();
      handler.next(err);
    } catch (e) {
      // Either a transient network error during refresh, or the retry itself
      // returned 401 (e.g. server-side clock skew / propagation delay).
      // Do NOT wipe the token or log the user out — just surface the error.
      _refreshing = null;
      debugPrint('[AuthInterceptor] transient error for ${options.path}: $e');
      handler.next(err);
    }
  }

  Future<bool> _isTokenExpiredOrExpiringSoon() async {
    final raw = await secureStorage.read(key: _tokenKey);
    if (raw == null) return false;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final expiresAt = map['expires_at'] as String?;
      if (expiresAt == null) return false;
      final expiry = DateTime.parse(expiresAt);
      // Refresh if within 60 seconds of expiry or already expired.
      return DateTime.now()
          .isAfter(expiry.subtract(const Duration(seconds: _kRefreshBufferSeconds)));
    } catch (_) {
      return false;
    }
  }

  Future<String?> _readAccessToken() async {
    final raw = await secureStorage.read(key: _tokenKey);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final token = map['access_token'] as String?;
      return (token != null && token.isNotEmpty) ? token : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _doRefresh(String baseUrl) async {
    final raw = await secureStorage.read(key: _tokenKey);
    if (raw == null) throw StateError('No stored token');

    final map = jsonDecode(raw) as Map<String, dynamic>;
    final refreshToken = map['refresh_token'] as String?;
    if (refreshToken == null || refreshToken.isEmpty) {
      throw StateError('Missing refresh token');
    }

    late final Response<dynamic> response;
    try {
      response = await Dio(BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
      )).post('/api/auth/refresh', data: {'refreshToken': refreshToken});
    } on DioException catch (e) {
      final sc = e.response?.statusCode;
      if (sc == 401 || sc == 403) throw _RefreshFailedError(e);
      rethrow;
    }

    final payload = response.data;
    if (payload is! Map<String, dynamic>) {
      throw StateError('Invalid refresh response');
    }

    final newAccessToken = payload['accessToken'] as String?;
    final newRefreshToken = payload['refreshToken'] as String?;
    if (newAccessToken == null || newRefreshToken == null) {
      throw StateError('Invalid refresh payload');
    }

    final expiresIn = payload['expiresIn'] as int? ?? 900;
    final newExpiresAt = DateTime.now()
        .add(Duration(seconds: expiresIn))
        .toIso8601String();

    final updated = <String, dynamic>{
      'access_token': newAccessToken,
      'refresh_token': newRefreshToken,
      'expires_at': newExpiresAt,
      if (map['role'] != null) 'role': map['role'],
    };

    await secureStorage.write(key: _tokenKey, value: jsonEncode(updated));
    debugPrint('[AuthInterceptor] refresh stored new token: ${newAccessToken.substring(0, 12)}...');
  }
}
