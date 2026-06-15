import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/boost_listing_entity.dart';
import '../repositories/boost_listing_repository.dart';

class BoostListingParams {
  final String listingId;
  final BoostPlan plan;
  final int? duration;
  const BoostListingParams({
    required this.listingId,
    required this.plan,
    this.duration,
  });
}

class BoostListing implements UseCase<BoostResultEntity, BoostListingParams> {
  final BoostListingRepository repository;

  BoostListing(this.repository);

  @override
  Future<Either<Failure, BoostResultEntity>> call(BoostListingParams params) {
    return repository.boostListing(
      params.listingId,
      params.plan,
      params.duration ?? params.plan.defaultDuration,
    );
  }
}
