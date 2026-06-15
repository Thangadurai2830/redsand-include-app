import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/listing_entity.dart';
import '../entities/listing_status.dart';
import '../repositories/listings_repository.dart';

class UpdateListingStatus
    extends UseCase<ListingEntity, UpdateListingStatusParams> {
  final ListingsRepository repository;

  UpdateListingStatus(this.repository);

  @override
  Future<Either<Failure, ListingEntity>> call(
          UpdateListingStatusParams params) =>
      repository.updateListingStatus(params.id, params.status);
}

class UpdateListingStatusParams extends Equatable {
  final String id;
  final ListingStatus status;

  const UpdateListingStatusParams({required this.id, required this.status});

  @override
  List<Object?> get props => [id, status];
}
