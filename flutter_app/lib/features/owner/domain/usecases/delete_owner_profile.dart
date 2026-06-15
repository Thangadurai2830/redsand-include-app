import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../repositories/owner_dashboard_repository.dart';

class DeleteOwnerProfile implements UseCase<void, NoParams> {
  final OwnerDashboardRepository repository;

  DeleteOwnerProfile(this.repository);

  @override
  Future<Either<Failure, void>> call(NoParams params) {
    return repository.deleteProfile();
  }
}
