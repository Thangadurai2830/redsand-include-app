import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/add_listing_draft_entity.dart';
import '../entities/created_listing_entity.dart';
import '../repositories/add_listing_repository.dart';

class CreateListing
    implements UseCase<CreatedListingEntity, AddListingDraftEntity> {
  final AddListingRepository repository;

  CreateListing(this.repository);

  @override
  Future<Either<Failure, CreatedListingEntity>> call(
      AddListingDraftEntity params) {
    return repository.createListing(params);
  }
}
