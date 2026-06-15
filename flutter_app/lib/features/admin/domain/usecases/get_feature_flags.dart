import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_feature_flag_entity.dart';
import '../repositories/admin_repository.dart';

class GetFeatureFlags implements UseCase<List<AdminFeatureFlagEntity>, NoParams> {
  final AdminRepository repository;
  GetFeatureFlags(this.repository);

  @override
  Future<Either<Failure, List<AdminFeatureFlagEntity>>> call(NoParams params) =>
      repository.getFeatureFlags();
}
