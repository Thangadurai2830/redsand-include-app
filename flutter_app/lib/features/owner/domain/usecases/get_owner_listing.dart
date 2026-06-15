import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/owner_listing_entity.dart';
import '../repositories/owner_dashboard_repository.dart';

class GetOwnerListing implements UseCase<OwnerListingEntity, String> {
  final OwnerDashboardRepository repository;

  GetOwnerListing(this.repository);

  @override
  Future<Either<Failure, OwnerListingEntity>> call(String listingId) {
    return repository.getListing(listingId);
  }
}
