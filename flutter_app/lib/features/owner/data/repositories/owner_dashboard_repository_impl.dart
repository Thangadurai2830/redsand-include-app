import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../domain/entities/owner_analytics_entity.dart';
import '../../domain/entities/owner_buyer_interest_entity.dart';
import '../../domain/entities/owner_listing_entity.dart';
import '../../domain/entities/owner_listing_status.dart';
import '../../domain/entities/owner_profile.dart';
import '../../domain/repositories/owner_dashboard_repository.dart';
import '../datasources/owner_dashboard_remote_data_source.dart';

class OwnerDashboardRepositoryImpl implements OwnerDashboardRepository {
  final OwnerDashboardRemoteDataSource remoteDataSource;

  OwnerDashboardRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, OwnerProfile>> getProfile() async {
    try {
      return Right(await remoteDataSource.getProfile());
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, OwnerProfile>> updateProfile(
      Map<String, dynamic> fields) async {
    try {
      return Right(await remoteDataSource.updateProfile(fields));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteProfile() async {
    try {
      await remoteDataSource.deleteProfile();
      return const Right<Failure, void>(null);
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<OwnerListingEntity>>> getListings() async {
    try {
      return Right(await remoteDataSource.getListings());
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, OwnerListingEntity>> getListing(
      String listingId) async {
    try {
      return Right(await remoteDataSource.getListing(listingId));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<OwnerBuyerInterestEntity>>> getInterests() async {
    try {
      return Right(await remoteDataSource.getInterests());
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, OwnerAnalyticsEntity>> getAnalytics() async {
    try {
      return Right(await remoteDataSource.getAnalytics());
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> boostListing(String listingId) async {
    try {
      await remoteDataSource.boostListing(listingId);
      return const Right<Failure, void>(null);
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
  Future<Either<Failure, OwnerListingEntity>> updateListing(
      String listingId, Map<String, dynamic> fields) async {
    try {
      return Right(await remoteDataSource.updateListing(listingId, fields));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, OwnerListingEntity>> updateListingStatus(
      String listingId, OwnerListingStatus status) async {
    try {
      return Right(await remoteDataSource.updateListingStatus(
          listingId, status.apiValue));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, OwnerListingEntity>> uploadListingMedia(
      String listingId, String filePath) async {
    try {
      return Right(
          await remoteDataSource.uploadListingMedia(listingId, filePath));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteListingMedia(
      String listingId, String mediaId) async {
    try {
      await remoteDataSource.deleteListingMedia(listingId, mediaId);
      return const Right<Failure, void>(null);
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }
}
