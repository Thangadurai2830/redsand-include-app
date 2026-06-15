import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../home/domain/entities/listing_entity.dart';
import '../../domain/entities/property_details_entity.dart';
import '../../domain/repositories/property_details_repository.dart';
import '../datasources/property_details_remote_data_source.dart';

class PropertyDetailsRepositoryImpl implements PropertyDetailsRepository {
  final PropertyDetailsRemoteDataSource remoteDataSource;

  PropertyDetailsRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, PropertyDetailsEntity>> getPropertyDetails(
      ListingEntity listing) async {
    try {
      return Right(await remoteDataSource.getPropertyDetails(listing));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveListing(String listingId) async {
    try {
      await remoteDataSource.saveListing(listingId);
      return const Right(null);
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> revealContact(String listingId) async {
    try {
      await remoteDataSource.revealContact(listingId);
      return const Right(null);
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }
}
