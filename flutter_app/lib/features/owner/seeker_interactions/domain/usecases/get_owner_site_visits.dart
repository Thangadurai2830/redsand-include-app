import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/owner_site_visit_entity.dart';
import '../repositories/seeker_interactions_repository.dart';

class GetOwnerSiteVisits
    implements UseCase<List<OwnerSiteVisitEntity>, NoParams> {
  final SeekerInteractionsRepository repository;

  GetOwnerSiteVisits(this.repository);

  @override
  Future<Either<Failure, List<OwnerSiteVisitEntity>>> call(NoParams params) {
    return repository.getSiteVisits();
  }
}
