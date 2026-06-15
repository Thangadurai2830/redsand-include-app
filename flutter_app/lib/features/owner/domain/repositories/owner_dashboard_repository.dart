import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/owner_analytics_entity.dart';
import '../entities/owner_buyer_interest_entity.dart';
import '../entities/owner_listing_entity.dart';
import '../entities/owner_listing_status.dart';
import '../entities/owner_profile.dart';

abstract class OwnerDashboardRepository {
  Future<Either<Failure, OwnerProfile>> getProfile();
  Future<Either<Failure, OwnerProfile>> updateProfile(
      Map<String, dynamic> fields);
  Future<Either<Failure, void>> deleteProfile();
  Future<Either<Failure, List<OwnerListingEntity>>> getListings();
  Future<Either<Failure, OwnerListingEntity>> getListing(String listingId);
  Future<Either<Failure, List<OwnerBuyerInterestEntity>>> getInterests();
  Future<Either<Failure, OwnerAnalyticsEntity>> getAnalytics();
  Future<Either<Failure, void>> boostListing(String listingId);
  Future<Either<Failure, void>> deleteListing(String listingId);
  Future<Either<Failure, OwnerListingEntity>> updateListing(
      String listingId, Map<String, dynamic> fields);
  Future<Either<Failure, OwnerListingEntity>> updateListingStatus(
      String listingId, OwnerListingStatus status);
  Future<Either<Failure, OwnerListingEntity>> uploadListingMedia(
      String listingId, String filePath);
  Future<Either<Failure, void>> deleteListingMedia(
      String listingId, String mediaId);
}
