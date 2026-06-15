import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/listing_entity.dart';
import '../repositories/listings_repository.dart';

class CreateListingUseCase
    extends UseCase<ListingEntity, Map<String, dynamic>> {
  final ListingsRepository repository;

  CreateListingUseCase(this.repository);

  @override
  Future<Either<Failure, ListingEntity>> call(Map<String, dynamic> params) =>
      repository.createListing(params);
}
