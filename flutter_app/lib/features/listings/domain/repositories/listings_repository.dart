import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/listing_entity.dart';
import '../entities/listing_status.dart';

abstract class ListingsRepository {
  Future<Either<Failure, List<ListingEntity>>> getListings({
    int page = 1,
    int pageSize = 20,
    String? query,
    String? listingFor,
    String? type,
    String? city,
  });

  Future<Either<Failure, ListingEntity>> getListingById(String id);

  Future<Either<Failure, ListingEntity>> createListing(
      Map<String, dynamic> fields);

  Future<Either<Failure, ListingEntity>> updateListing(
      String id, Map<String, dynamic> fields);

  Future<Either<Failure, void>> deleteListing(String id);

  Future<Either<Failure, ListingEntity>> updateListingStatus(
      String id, ListingStatus status);

  Future<Either<Failure, void>> deleteListingMedia(String mediaId);
}
