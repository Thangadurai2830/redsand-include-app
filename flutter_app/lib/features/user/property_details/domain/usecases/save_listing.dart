import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../../core/error/failures.dart';
import '../../../../../../core/usecases/usecase.dart';
import '../repositories/property_details_repository.dart';

class SaveListing implements UseCase<void, SaveListingParams> {
  final PropertyDetailsRepository repository;

  SaveListing(this.repository);

  @override
  Future<Either<Failure, void>> call(SaveListingParams params) {
    return repository.saveListing(params.listingId);
  }
}

class SaveListingParams extends Equatable {
  final String listingId;

  const SaveListingParams({required this.listingId});

  @override
  List<Object?> get props => [listingId];
}
