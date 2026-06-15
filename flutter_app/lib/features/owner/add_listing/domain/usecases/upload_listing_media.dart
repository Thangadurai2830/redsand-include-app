import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../repositories/add_listing_repository.dart';

class UploadListingMediaParams extends Equatable {
  final String listingId;
  final List<String> filePaths;
  final bool isVideo;

  const UploadListingMediaParams({
    required this.listingId,
    required this.filePaths,
    required this.isVideo,
  });

  @override
  List<Object?> get props => [listingId, filePaths, isVideo];
}

class UploadListingMedia
    implements UseCase<List<String>, UploadListingMediaParams> {
  final AddListingRepository repository;

  UploadListingMedia(this.repository);

  @override
  Future<Either<Failure, List<String>>> call(UploadListingMediaParams params) {
    return repository.uploadMedia(
      listingId: params.listingId,
      filePaths: params.filePaths,
      isVideo: params.isVideo,
    );
  }
}
