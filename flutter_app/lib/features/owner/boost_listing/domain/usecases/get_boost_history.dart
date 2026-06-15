import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/boost_history_entity.dart';
import '../repositories/boost_listing_repository.dart';

class GetBoostHistory {
  final BoostListingRepository repository;

  GetBoostHistory(this.repository);

  Future<Either<Failure, List<BoostHistoryEntity>>> call(
      {int page = 1, int limit = 20}) {
    return repository.getBoostHistory(page: page, limit: limit);
  }
}
