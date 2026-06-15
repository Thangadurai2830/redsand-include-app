import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../../../../owner/domain/entities/owner_buyer_interest_entity.dart';
import '../repositories/seeker_interactions_repository.dart';

class GetOwnerSeekerInterests
    implements UseCase<List<OwnerBuyerInterestEntity>, NoParams> {
  final SeekerInteractionsRepository repository;

  GetOwnerSeekerInterests(this.repository);

  @override
  Future<Either<Failure, List<OwnerBuyerInterestEntity>>> call(
      NoParams params) {
    return repository.getInterests();
  }
}
