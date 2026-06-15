import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/owner_listing_entity.dart';
import '../entities/owner_listing_status.dart';
import '../repositories/owner_dashboard_repository.dart';

class UpdateOwnerListingStatusParams {
  final String listingId;
  final OwnerListingStatus status;

  const UpdateOwnerListingStatusParams({
    required this.listingId,
    required this.status,
  });
}

class UpdateOwnerListingStatus
    implements UseCase<OwnerListingEntity, UpdateOwnerListingStatusParams> {
  final OwnerDashboardRepository repository;

  UpdateOwnerListingStatus(this.repository);

  @override
  Future<Either<Failure, OwnerListingEntity>> call(
      UpdateOwnerListingStatusParams params) {
    return repository.updateListingStatus(params.listingId, params.status);
  }
}
