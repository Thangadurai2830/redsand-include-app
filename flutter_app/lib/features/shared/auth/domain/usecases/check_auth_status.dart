import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/user_role.dart';
import '../repositories/auth_repository.dart';

class AuthStatus {
  final bool isAuthenticated;
  final UserRole? role;

  const AuthStatus({required this.isAuthenticated, this.role});
}

class CheckAuthStatus implements UseCase<AuthStatus, NoParams> {
  final AuthRepository repository;

  CheckAuthStatus(this.repository);

  @override
  Future<Either<Failure, AuthStatus>> call(NoParams params) async {
    final result = await repository.getStoredToken();

    return result.fold(
      (failure) => Left(failure),
      (token) async {
        if (token == null) {
          return const Right(AuthStatus(isAuthenticated: false));
        }

        if (!token.isExpired) {
          return Right(AuthStatus(isAuthenticated: true, role: token.role));
        }

        // Access token expired — try refresh.
        // Only clear the stored token when the server explicitly rejects it
        // (TokenExpiredFailure). A network/connectivity failure is transient —
        // keep the token so the next launch can retry instead of forcing logout.
        final refreshResult = await repository.refreshToken(token.refreshToken);
        if (refreshResult.isLeft()) {
          final failure = refreshResult.fold((f) => f, (_) => null);
          if (failure is TokenExpiredFailure) {
            await repository.clearToken();
          }
          return const Right(AuthStatus(isAuthenticated: false));
        }
        final newToken =
            refreshResult.getOrElse(() => throw StateError('unreachable'));
        return Right(AuthStatus(isAuthenticated: true, role: newToken.role));
      },
    );
  }
}
