import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/owner_profile.dart';
import '../repositories/owner_dashboard_repository.dart';

class UpdateOwnerProfile
    extends UseCase<OwnerProfile, UpdateOwnerProfileParams> {
  final OwnerDashboardRepository repository;

  UpdateOwnerProfile(this.repository);

  @override
  Future<Either<Failure, OwnerProfile>> call(UpdateOwnerProfileParams params) {
    return repository.updateProfile(params.fields);
  }
}

class UpdateOwnerProfileParams {
  final Map<String, dynamic> fields;

  const UpdateOwnerProfileParams(this.fields);
}
