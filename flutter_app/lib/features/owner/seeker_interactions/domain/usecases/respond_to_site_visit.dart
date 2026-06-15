import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/owner_site_visit_entity.dart';
import '../repositories/seeker_interactions_repository.dart';

class RespondToSiteVisitParams {
  final String visitId;
  final SiteVisitStatus response;

  const RespondToSiteVisitParams({
    required this.visitId,
    required this.response,
  });
}

class RespondToSiteVisit
    implements UseCase<OwnerSiteVisitEntity, RespondToSiteVisitParams> {
  final SeekerInteractionsRepository repository;

  RespondToSiteVisit(this.repository);

  @override
  Future<Either<Failure, OwnerSiteVisitEntity>> call(
      RespondToSiteVisitParams params) {
    return repository.respondToSiteVisit(params.visitId, params.response);
  }
}
