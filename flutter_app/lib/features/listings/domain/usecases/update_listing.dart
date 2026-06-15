import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/listing_entity.dart';
import '../repositories/listings_repository.dart';

class UpdateListing extends UseCase<ListingEntity, UpdateListingParams> {
  final ListingsRepository repository;

  UpdateListing(this.repository);

  @override
  Future<Either<Failure, ListingEntity>> call(UpdateListingParams params) =>
      repository.updateListing(params.id, params.fields);
}

class UpdateListingParams extends Equatable {
  final String id;
  final Map<String, dynamic> fields;

  const UpdateListingParams({required this.id, required this.fields});

  @override
  List<Object?> get props => [id, fields];
}
