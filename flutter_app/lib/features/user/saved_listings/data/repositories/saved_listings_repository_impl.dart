import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../domain/entities/saved_listing_entity.dart';
import '../../domain/repositories/saved_listings_repository.dart';
import '../datasources/saved_listings_remote_data_source.dart';

class SavedListingsRepositoryImpl implements SavedListingsRepository {
  final SavedListingsRemoteDataSource remoteDataSource;

  SavedListingsRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, List<SavedListingEntity>>> getSavedListings() async {
    try {
      return Right(await remoteDataSource.getSavedListings());
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> addSavedListing(String listingId) async {
    try {
      await remoteDataSource.addSavedListing(listingId);
      return const Right(null);
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> removeSavedListing(String listingId) async {
    try {
      await remoteDataSource.removeSavedListing(listingId);
      return const Right(null);
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }
}
