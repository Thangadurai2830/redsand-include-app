import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/create_listing_params.dart';
import '../entities/seller_analytics_entity.dart';
import '../entities/seller_buyer_inquiry_entity.dart';
import '../entities/seller_lead_entity.dart';
import '../entities/seller_listing_detail_entity.dart';
import '../entities/seller_listing_entity.dart';
import '../entities/seller_profile_entity.dart';

abstract class SellerDashboardRepository {
  // Profile
  Future<Either<Failure, SellerProfileEntity>> getSellerProfile();

  // Listings
  Future<Either<Failure, List<SellerListingEntity>>> getListings();
  Future<Either<Failure, SellerListingDetailEntity>> createListing(
      CreateListingParams params);
  Future<Either<Failure, SellerListingDetailEntity>> getListingDetail(
      String listingId);
  Future<Either<Failure, SellerListingDetailEntity>> updateListing(
      UpdateListingParams params);
  Future<Either<Failure, void>> deleteListing(String listingId);

  // Media
  Future<Either<Failure, SellerListingDetailEntity>> uploadListingMedia(
      UploadListingMediaParams params);
  Future<Either<Failure, void>> deleteListingMedia(
      DeleteListingMediaParams params);

  // Leads
  Future<Either<Failure, List<SellerLeadEntity>>> getLeads();
  Future<Either<Failure, SellerLeadEntity>> sendCounterOffer(
      CounterOfferParams params);

  // Analytics
  Future<Either<Failure, SellerAnalyticsEntity>> getAnalytics();

  // Legacy (kept for backward-compat with existing bloc)
  Future<Either<Failure, List<SellerBuyerInquiryEntity>>> getInquiries();
  Future<Either<Failure, void>> featureListing(String listingId);
}
