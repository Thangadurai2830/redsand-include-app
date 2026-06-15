import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/add_listing_draft_entity.dart';
import '../repositories/add_listing_repository.dart';

class GenerateAiContent
    implements UseCase<Map<String, dynamic>, AddListingDraftEntity> {
  final AddListingRepository repository;

  GenerateAiContent(this.repository);

  @override
  Future<Either<Failure, Map<String, dynamic>>> call(
      AddListingDraftEntity params) {
    return repository.generateAiContent(params);
  }
}
