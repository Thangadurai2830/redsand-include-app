import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../repositories/owner_dashboard_repository.dart';

class DeleteOwnerListingMediaParams extends Equatable {
  final String listingId;
  final String mediaId;

  const DeleteOwnerListingMediaParams({
    required this.listingId,
    required this.mediaId,
  });

  @override
  List<Object?> get props => [listingId, mediaId];
}

class DeleteOwnerListingMedia
    implements UseCase<void, DeleteOwnerListingMediaParams> {
  final OwnerDashboardRepository repository;

  DeleteOwnerListingMedia(this.repository);

  @override
  Future<Either<Failure, void>> call(DeleteOwnerListingMediaParams params) {
    return repository.deleteListingMedia(params.listingId, params.mediaId);
  }
}
