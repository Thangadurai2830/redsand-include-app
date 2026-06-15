import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/entities/listing_status.dart';
import '../../domain/repositories/listings_repository.dart';
import '../datasources/listings_remote_data_source.dart';

class ListingsRepositoryImpl implements ListingsRepository {
  final ListingsRemoteDataSource remoteDataSource;

  ListingsRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, List<ListingEntity>>> getListings({
    int page = 1,
    int pageSize = 20,
    String? query,
    String? listingFor,
    String? type,
    String? city,
  }) async {
    try {
      final result = await remoteDataSource.getListings(
        page: page,
        pageSize: pageSize,
        query: query,
        listingFor: listingFor,
        type: type,
        city: city,
      );
      return Right(result);
    } on NetworkFailure catch (e) {
      return Left(NetworkFailure(
          message: e.message));
    } catch (_) {
      return const Left(NetworkFailure(message: 'Unexpected error'));
    }
  }

  @override
  Future<Either<Failure, ListingEntity>> getListingById(String id) async {
    try {
      return Right(await remoteDataSource.getListingById(id));
    } on NetworkFailure catch (e) {
      return Left(NetworkFailure(
          message: e.message));
    } catch (_) {
      return const Left(NetworkFailure(message: 'Unexpected error'));
    }
  }

  @override
  Future<Either<Failure, ListingEntity>> createListing(
      Map<String, dynamic> fields) async {
    try {
      return Right(await remoteDataSource.createListing(fields));
    } on NetworkFailure catch (e) {
      return Left(NetworkFailure(
          message: e.message));
    } catch (_) {
      return const Left(NetworkFailure(message: 'Unexpected error'));
    }
  }

  @override
  Future<Either<Failure, ListingEntity>> updateListing(
      String id, Map<String, dynamic> fields) async {
    try {
      return Right(await remoteDataSource.updateListing(id, fields));
    } on NetworkFailure catch (e) {
      return Left(NetworkFailure(
          message: e.message));
    } catch (_) {
      return const Left(NetworkFailure(message: 'Unexpected error'));
    }
  }

  @override
  Future<Either<Failure, void>> deleteListing(String id) async {
    try {
      await remoteDataSource.deleteListing(id);
      return const Right<Failure, void>(null);
    } on NetworkFailure catch (e) {
      return Left(NetworkFailure(
          message: e.message));
    } catch (_) {
      return const Left(NetworkFailure(message: 'Unexpected error'));
    }
  }

  @override
  Future<Either<Failure, ListingEntity>> updateListingStatus(
      String id, ListingStatus status) async {
    try {
      return Right(
          await remoteDataSource.updateListingStatus(id, status.apiValue));
    } on NetworkFailure catch (e) {
      return Left(NetworkFailure(
          message: e.message));
    } catch (_) {
      return const Left(NetworkFailure(message: 'Unexpected error'));
    }
  }

  @override
  Future<Either<Failure, void>> deleteListingMedia(String mediaId) async {
    try {
      await remoteDataSource.deleteListingMedia(mediaId);
      return const Right<Failure, void>(null);
    } on NetworkFailure catch (e) {
      return Left(NetworkFailure(
          message: e.message));
    } catch (_) {
      return const Left(NetworkFailure(message: 'Unexpected error'));
    }
  }
}
