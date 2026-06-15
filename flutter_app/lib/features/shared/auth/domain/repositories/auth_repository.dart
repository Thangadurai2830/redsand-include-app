import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../entities/auth_token.dart';

abstract class AuthRepository {
  Future<Either<Failure, AuthToken?>> getStoredToken();
  Future<Either<Failure, AuthToken>> refreshToken(String refreshToken);
  Future<Either<Failure, void>> clearToken();
  Future<Either<Failure, void>> revokeToken();
  Future<Either<Failure, AuthToken>> login(String username, String password,
      {String? role, String? cfToken});
  Future<Either<Failure, AuthToken>> loginWithGoogle(String idToken);
}
