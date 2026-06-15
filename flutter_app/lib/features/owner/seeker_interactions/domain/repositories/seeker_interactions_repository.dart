import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../owner/domain/entities/owner_buyer_interest_entity.dart';
import '../entities/owner_site_visit_entity.dart';

abstract class SeekerInteractionsRepository {
  Future<Either<Failure, List<OwnerBuyerInterestEntity>>> getInterests();
  Future<Either<Failure, List<OwnerSiteVisitEntity>>> getSiteVisits();
  Future<Either<Failure, OwnerSiteVisitEntity>> respondToSiteVisit(
      String visitId, SiteVisitStatus response);
}
