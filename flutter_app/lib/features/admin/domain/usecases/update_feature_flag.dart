import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_feature_flag_entity.dart';
import '../repositories/admin_repository.dart';

class UpdateFeatureFlagParams extends Equatable {
  final String key;
  final bool? enabled;
  final dynamic value;

  const UpdateFeatureFlagParams({required this.key, this.enabled, this.value});

  @override
  List<Object?> get props => [key, enabled, value];
}

class UpdateFeatureFlag implements UseCase<AdminFeatureFlagEntity, UpdateFeatureFlagParams> {
  final AdminRepository repository;
  UpdateFeatureFlag(this.repository);

  @override
  Future<Either<Failure, AdminFeatureFlagEntity>> call(UpdateFeatureFlagParams params) =>
      repository.updateFeatureFlag(params.key, enabled: params.enabled, value: params.value);
}
