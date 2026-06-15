import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../domain/entities/add_listing_draft_entity.dart';
import '../../domain/entities/created_listing_entity.dart';
import '../../domain/repositories/add_listing_repository.dart';
import '../datasources/add_listing_remote_data_source.dart';

class AddListingRepositoryImpl implements AddListingRepository {
  final AddListingRemoteDataSource remoteDataSource;

  AddListingRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, CreatedListingEntity>> createListing(
      AddListingDraftEntity draft) async {
    try {
      final result = await remoteDataSource.createListing(draft);
      return Right(result);
    } on NetworkFailure catch (e) {
      return Left(
          NetworkFailure(message: e.message));
    } catch (_) {
      return const Left(
          NetworkFailure(message: 'Unexpected error creating listing'));
    }
  }

  @override
  Future<Either<Failure, List<String>>> uploadMedia({
    required String listingId,
    required List<String> filePaths,
    required bool isVideo,
  }) async {
    try {
      final urls = await remoteDataSource.uploadMedia(
        listingId: listingId,
        filePaths: filePaths,
        isVideo: isVideo,
      );
      return Right(urls);
    } on NetworkFailure catch (e) {
      return Left(
          NetworkFailure(message: e.message));
    } catch (_) {
      return const Left(
          NetworkFailure(message: 'Unexpected error uploading media'));
    }
  }

  @override
  Future<Either<Failure, void>> deleteMedia({
    required String listingId,
    required String mediaId,
  }) async {
    try {
      await remoteDataSource.deleteMedia(
          listingId: listingId, mediaId: mediaId);
      return const Right<Failure, void>(null);
    } on NetworkFailure catch (e) {
      return Left(
          NetworkFailure(message: e.message));
    } catch (_) {
      return const Left(
          NetworkFailure(message: 'Unexpected error deleting media'));
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> generateAiContent(
      AddListingDraftEntity draft) async {
    try {
      final result = await remoteDataSource.generateAiContent(draft);
      return Right(result);
    } on NetworkFailure catch (e) {
      return Left(NetworkFailure(
          message: e.message));
    } catch (_) {
      return const Left(
          NetworkFailure(message: 'Unexpected error generating AI content'));
    }
  }
}
