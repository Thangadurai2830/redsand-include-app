import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/contact_history_entity.dart';
import '../repositories/contact_repository.dart';

class GetContactHistory {
  final ContactRepository repository;

  GetContactHistory(this.repository);

  Future<Either<Failure, List<ContactHistoryEntity>>> call({
    int page = 1,
    int limit = 20,
    String? type,
  }) {
    return repository.getContactHistory(page: page, limit: limit, type: type);
  }
}
