import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../owner/domain/entities/owner_buyer_interest_entity.dart';
import '../../domain/entities/owner_site_visit_entity.dart';
import '../../domain/repositories/seeker_interactions_repository.dart';
import '../datasources/seeker_interactions_remote_data_source.dart';

class SeekerInteractionsRepositoryImpl implements SeekerInteractionsRepository {
  final SeekerInteractionsRemoteDataSource remoteDataSource;

  SeekerInteractionsRepositoryImpl({required this.remoteDataSource});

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
  Future<Either<Failure, List<OwnerSiteVisitEntity>>> getSiteVisits() async {
    try {
      return Right(await remoteDataSource.getSiteVisits());
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, OwnerSiteVisitEntity>> respondToSiteVisit(
      String visitId, SiteVisitStatus response) async {
    try {
      return Right(await remoteDataSource.respondToSiteVisit(
          visitId, response.apiValue));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }
}
