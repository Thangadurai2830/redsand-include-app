import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/listing_entity.dart';
import '../repositories/listings_repository.dart';

class GetListingById extends UseCase<ListingEntity, String> {
  final ListingsRepository repository;

  GetListingById(this.repository);

  @override
  Future<Either<Failure, ListingEntity>> call(String params) =>
      repository.getListingById(params);
}
