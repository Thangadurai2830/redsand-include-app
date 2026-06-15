import 'package:dio/dio.dart';
import '../../../../../core/error/failures.dart';
import '../models/auth_token_model.dart';

abstract class AuthRemoteDataSource {
  Future<AuthTokenModel> loginWithGoogle(String idToken);
  Future<AuthTokenModel> login(String email, String password, {String? role, String? cfToken});
  Future<AuthTokenModel> refreshToken(String refreshToken);
  Future<void> revokeToken(String refreshToken);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final Dio dio;
  AuthRemoteDataSourceImpl({required this.dio});

  @override
  Future<AuthTokenModel> loginWithGoogle(String idToken) async {
    try {
      final response = await dio.post(
        '/api/auth/google',
        data: {'idToken': idToken}, // backend field name
      );
      return AuthTokenModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final msg =
          (e.response?.data as Map<String, dynamic>?)?['error'] as String?;
      throw NetworkFailure(message: msg ?? 'Google login failed');
    }
  }

  @override
  Future<AuthTokenModel> login(String email, String password,
      {String? role, String? cfToken}) async {
    try {
      final response = await dio.post(
        '/api/auth/login',
        data: {
          'email': email,
          'password': password,
          if (role != null) 'role': role,
          if (cfToken != null) 'cfToken': cfToken,
        },
      );
      return AuthTokenModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final msg =
          (e.response?.data as Map<String, dynamic>?)?['error'] as String?;
      throw NetworkFailure(message: msg ?? 'Login failed');
    }
  }

  @override
  Future<AuthTokenModel> refreshToken(String refreshToken) async {
    try {
      final response = await dio.post(
        '/api/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      return AuthTokenModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;
      // 401/403 means the server explicitly rejected the refresh token —
      // it is invalid or revoked. Any other error (timeout, no network, 5xx)
      // is a transient failure and should not wipe the stored token.
      if (statusCode == 401 || statusCode == 403) {
        throw const TokenExpiredFailure();
      }
      final msg =
          (e.response?.data as Map<String, dynamic>?)?['error'] as String?;
      throw NetworkFailure(message: msg ?? 'Token refresh failed');
    }
  }

  @override
  Future<void> revokeToken(String refreshToken) async {
    try {
      await dio.post(
        '/api/auth/logout',
        data: {'refreshToken': refreshToken},
      );
    } on DioException {
      // Best-effort — ignore server errors during logout.
    }
  }
}
