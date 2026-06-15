import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../../../auth/domain/entities/auth_token.dart';
import '../entities/register_user.dart';
import '../repositories/register_repository.dart';

class RegisterUserUsecase implements UseCase<AuthToken, RegisterUser> {
  final RegisterRepository repository;

  RegisterUserUsecase(this.repository);

  @override
  Future<Either<Failure, AuthToken>> call(RegisterUser params) {
    return repository.register(params);
  }
}
