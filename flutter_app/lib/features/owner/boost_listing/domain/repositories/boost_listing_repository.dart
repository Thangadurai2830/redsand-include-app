import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/boost_history_entity.dart';
import '../entities/boost_listing_entity.dart';

abstract class BoostListingRepository {
  Future<Either<Failure, BoostResultEntity>> boostListing(
    String listingId,
    BoostPlan plan,
    int duration,
  );
  Future<Either<Failure, List<BoostHistoryEntity>>> getBoostHistory({
    int page,
    int limit,
  });
}
