import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/owner_listing_entity.dart';
import '../repositories/owner_dashboard_repository.dart';

class UploadOwnerListingMediaParams extends Equatable {
  final String listingId;
  final String filePath;

  const UploadOwnerListingMediaParams({
    required this.listingId,
    required this.filePath,
  });

  @override
  List<Object?> get props => [listingId, filePath];
}

class UploadOwnerListingMedia
    implements UseCase<OwnerListingEntity, UploadOwnerListingMediaParams> {
  final OwnerDashboardRepository repository;

  UploadOwnerListingMedia(this.repository);

  @override
  Future<Either<Failure, OwnerListingEntity>> call(
      UploadOwnerListingMediaParams params) {
    return repository.uploadListingMedia(params.listingId, params.filePath);
  }
}
