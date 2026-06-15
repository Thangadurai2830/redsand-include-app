import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../domain/entities/create_listing_params.dart';
import '../../domain/entities/seller_analytics_entity.dart';
import '../../domain/entities/seller_buyer_inquiry_entity.dart';
import '../../domain/entities/seller_lead_entity.dart';
import '../../domain/entities/seller_listing_detail_entity.dart';
import '../../domain/entities/seller_listing_entity.dart';
import '../../domain/entities/seller_profile_entity.dart';
import '../../domain/repositories/seller_dashboard_repository.dart';
import '../datasources/seller_dashboard_remote_data_source.dart';

class SellerDashboardRepositoryImpl implements SellerDashboardRepository {
  final SellerDashboardRemoteDataSource remoteDataSource;

  SellerDashboardRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, SellerProfileEntity>> getSellerProfile() async {
    try {
      return Right(await remoteDataSource.getSellerProfile());
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<SellerListingEntity>>> getListings() async {
    try {
      return Right(await remoteDataSource.getListings());
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, SellerListingDetailEntity>> createListing(
      CreateListingParams params) async {
    try {
      return Right(await remoteDataSource.createListing(params));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, SellerListingDetailEntity>> getListingDetail(
      String listingId) async {
    try {
      return Right(await remoteDataSource.getListingDetail(listingId));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, SellerListingDetailEntity>> updateListing(
      UpdateListingParams params) async {
    try {
      return Right(await remoteDataSource.updateListing(params));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteListing(String listingId) async {
    try {
      await remoteDataSource.deleteListing(listingId);
      return const Right<Failure, void>(null);
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, SellerListingDetailEntity>> uploadListingMedia(
      UploadListingMediaParams params) async {
    try {
      return Right(await remoteDataSource.uploadListingMedia(params));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteListingMedia(
      DeleteListingMediaParams params) async {
    try {
      await remoteDataSource.deleteListingMedia(params);
      return const Right<Failure, void>(null);
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<SellerLeadEntity>>> getLeads() async {
    try {
      return Right(await remoteDataSource.getLeads());
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, SellerLeadEntity>> sendCounterOffer(
      CounterOfferParams params) async {
    try {
      return Right(await remoteDataSource.sendCounterOffer(params));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, SellerAnalyticsEntity>> getAnalytics() async {
    try {
      return Right(await remoteDataSource.getAnalytics());
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<SellerBuyerInquiryEntity>>> getInquiries() async {
    try {
      return Right(await remoteDataSource.getInquiries());
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> featureListing(String listingId) async {
    try {
      await remoteDataSource.featureListing(listingId);
      return const Right<Failure, void>(null);
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }
}
