import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../../../core/error/failures.dart';
import '../models/auth_token_model.dart';

abstract class AuthLocalDataSource {
  Future<AuthTokenModel?> getToken();
  Future<void> saveToken(AuthTokenModel token);
  Future<void> deleteToken();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  static const _tokenKey = 'auth_token';

  final FlutterSecureStorage secureStorage;

  AuthLocalDataSourceImpl({required this.secureStorage});

  @override
  Future<AuthTokenModel?> getToken() async {
    final raw = await secureStorage.read(key: _tokenKey);
    if (raw == null) return null;
    try {
      return AuthTokenModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      // Corrupted or outdated token — treat as unauthenticated.
      await secureStorage.delete(key: _tokenKey);
      return null;
    } catch (_) {
      throw const CacheFailure();
    }
  }

  @override
  Future<void> saveToken(AuthTokenModel token) async {
    await secureStorage.write(key: _tokenKey, value: jsonEncode(token.toJson()));
  }

  @override
  Future<void> deleteToken() async {
    await secureStorage.delete(key: _tokenKey);
  }
}
