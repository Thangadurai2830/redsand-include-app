import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../repositories/owner_dashboard_repository.dart';

class DeleteOwnerListing implements UseCase<void, String> {
  final OwnerDashboardRepository repository;

  DeleteOwnerListing(this.repository);

  @override
  Future<Either<Failure, void>> call(String listingId) {
    return repository.deleteListing(listingId);
  }
}
