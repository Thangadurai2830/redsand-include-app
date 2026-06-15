import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../repositories/add_listing_repository.dart';

class DeleteListingMediaParams {
  final String listingId;
  final String mediaId;

  const DeleteListingMediaParams(
      {required this.listingId, required this.mediaId});
}

class DeleteListingMedia {
  final AddListingRepository repository;

  DeleteListingMedia(this.repository);

  Future<Either<Failure, void>> call(DeleteListingMediaParams params) {
    return repository.deleteMedia(
      listingId: params.listingId,
      mediaId: params.mediaId,
    );
  }
}
