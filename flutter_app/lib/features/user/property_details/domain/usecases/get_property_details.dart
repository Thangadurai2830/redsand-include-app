import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../../core/error/failures.dart';
import '../../../../../../core/usecases/usecase.dart';
import '../../../home/domain/entities/listing_entity.dart';
import '../entities/property_details_entity.dart';
import '../repositories/property_details_repository.dart';

class GetPropertyDetails implements UseCase<PropertyDetailsEntity, GetPropertyDetailsParams> {
  final PropertyDetailsRepository repository;

  GetPropertyDetails(this.repository);

  @override
  Future<Either<Failure, PropertyDetailsEntity>> call(GetPropertyDetailsParams params) {
    return repository.getPropertyDetails(params.listing);
  }
}

class GetPropertyDetailsParams extends Equatable {
  final ListingEntity listing;

  const GetPropertyDetailsParams({required this.listing});

  @override
  List<Object?> get props => [listing];
}
