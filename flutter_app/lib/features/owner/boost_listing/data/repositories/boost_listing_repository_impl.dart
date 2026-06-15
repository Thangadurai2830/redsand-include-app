import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../domain/entities/boost_history_entity.dart';
import '../../domain/entities/boost_listing_entity.dart';
import '../../domain/repositories/boost_listing_repository.dart';
import '../datasources/boost_listing_remote_data_source.dart';

class BoostListingRepositoryImpl implements BoostListingRepository {
  final BoostListingRemoteDataSource remoteDataSource;

  BoostListingRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, BoostResultEntity>> boostListing(
      String listingId, BoostPlan plan, int duration) async {
    try {
      return Right(await remoteDataSource.boostListing(listingId, plan, duration));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<BoostHistoryEntity>>> getBoostHistory(
      {int page = 1, int limit = 20}) async {
    try {
      final result =
          await remoteDataSource.getBoostHistory(page: page, limit: limit);
      return Right(result);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }
}
