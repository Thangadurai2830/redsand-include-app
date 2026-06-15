import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../../../auth/domain/entities/auth_token.dart';
import '../entities/register_user.dart';

abstract class RegisterRepository {
  Future<Either<Failure, AuthToken>> register(RegisterUser user);
}
