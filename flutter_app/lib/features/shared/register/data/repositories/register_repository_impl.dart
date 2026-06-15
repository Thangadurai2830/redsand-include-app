import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../../../auth/data/datasources/auth_local_data_source.dart';
import '../../../auth/domain/entities/auth_token.dart';
import '../../domain/entities/register_user.dart';
import '../../domain/repositories/register_repository.dart';
import '../datasources/register_remote_data_source.dart';
import '../models/register_request_model.dart';

class RegisterRepositoryImpl implements RegisterRepository {
  final RegisterRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;

  RegisterRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, AuthToken>> register(RegisterUser user) async {
    try {
      final model = RegisterRequestModel.fromEntity(user);
      final token = await remoteDataSource.register(model);
      await localDataSource.saveToken(token);
      return Right(token);
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }
}
