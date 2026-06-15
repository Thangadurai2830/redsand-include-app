import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/owner_listing_entity.dart';
import '../repositories/owner_dashboard_repository.dart';

class UpdateOwnerListingParams {
  final String listingId;
  final Map<String, dynamic> fields;

  const UpdateOwnerListingParams(
      {required this.listingId, required this.fields});
}

class UpdateOwnerListing
    implements UseCase<OwnerListingEntity, UpdateOwnerListingParams> {
  final OwnerDashboardRepository repository;

  UpdateOwnerListing(this.repository);

  @override
  Future<Either<Failure, OwnerListingEntity>> call(
      UpdateOwnerListingParams params) {
    return repository.updateListing(params.listingId, params.fields);
  }
}
