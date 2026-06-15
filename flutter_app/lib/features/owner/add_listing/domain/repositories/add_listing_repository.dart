import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/add_listing_draft_entity.dart';
import '../entities/created_listing_entity.dart';

abstract class AddListingRepository {
  Future<Either<Failure, CreatedListingEntity>> createListing(
      AddListingDraftEntity draft);
  Future<Either<Failure, List<String>>> uploadMedia({
    required String listingId,
    required List<String> filePaths,
    required bool isVideo,
  });
  Future<Either<Failure, void>> deleteMedia({
    required String listingId,
    required String mediaId,
  });
  Future<Either<Failure, Map<String, dynamic>>> generateAiContent(
      AddListingDraftEntity draft);
}
