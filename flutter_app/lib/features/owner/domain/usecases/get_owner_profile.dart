import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/owner_profile.dart';
import '../repositories/owner_dashboard_repository.dart';

class GetOwnerProfile extends UseCase<OwnerProfile, NoParams> {
  final OwnerDashboardRepository repository;

  GetOwnerProfile(this.repository);

  @override
  Future<Either<Failure, OwnerProfile>> call(NoParams params) {
    return repository.getProfile();
  }
}
