import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/owner/add_listing/domain/entities/add_listing_draft_entity.dart';
import 'package:flutter_app/features/owner/add_listing/domain/entities/created_listing_entity.dart';
import 'package:flutter_app/features/owner/add_listing/domain/repositories/add_listing_repository.dart';
import 'package:flutter_app/features/owner/add_listing/domain/usecases/create_listing.dart';
import 'package:flutter_app/features/owner/add_listing/domain/usecases/delete_listing_media.dart';
import 'package:flutter_app/features/owner/add_listing/domain/usecases/upload_listing_media.dart';

// ─── Fake repository ─────────────────────────────────────────────────────────

class _FakeRepo implements AddListingRepository {
  final Either<Failure, CreatedListingEntity> createResult;
  final Either<Failure, List<String>> uploadResult;
  final Either<Failure, void> deleteResult;
  final Either<Failure, Map<String, dynamic>> aiResult;

  String? lastDeleteListingId;
  String? lastDeleteMediaId;
  UploadListingMediaParams? lastUploadParams;

  _FakeRepo({
    Either<Failure, CreatedListingEntity>? create,
    Either<Failure, List<String>>? upload,
    Either<Failure, void>? delete,
    Either<Failure, Map<String, dynamic>>? ai,
  })  : createResult = create ??
            const Right(CreatedListingEntity(
              id: 'new-1',
              title: 'New Listing',
              moderationStatus: ModerationStatus.pending,
            )),
        uploadResult = upload ?? const Right(['https://cdn.test/img.jpg']),
        deleteResult = delete ?? const Right(null),
        aiResult = ai ?? const Right({'description': 'Nice place'});

  @override
  Future<Either<Failure, CreatedListingEntity>> createListing(
          AddListingDraftEntity draft) async =>
      createResult;

  @override
  Future<Either<Failure, List<String>>> uploadMedia({
    required String listingId,
    required List<String> filePaths,
    required bool isVideo,
  }) async {
    lastUploadParams = UploadListingMediaParams(
        listingId: listingId, filePaths: filePaths, isVideo: isVideo);
    return uploadResult;
  }

  @override
  Future<Either<Failure, void>> deleteMedia({
    required String listingId,
    required String mediaId,
  }) async {
    lastDeleteListingId = listingId;
    lastDeleteMediaId = mediaId;
    return deleteResult;
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> generateAiContent(
          AddListingDraftEntity draft) async =>
      aiResult;
}

// ─── Tests ───────────────────────────────────────────────────────────────────

void main() {
  group('CreateListing', () {
    test('returns Right(CreatedListingEntity) on success', () async {
      final uc = CreateListing(_FakeRepo());
      final result = await uc(const AddListingDraftEntity());
      result.fold((_) => fail('expected right'), (listing) {
        expect(listing.id, 'new-1');
        expect(listing.moderationStatus, ModerationStatus.pending);
      });
    });

    test('propagates Left on failure', () async {
      final uc = CreateListing(_FakeRepo(create: const Left(NetworkFailure())));
      final result = await uc(const AddListingDraftEntity());
      expect(result, const Left(NetworkFailure()));
    });
  });

  group('UploadListingMedia', () {
    test('returns Right(urls) on success', () async {
      final repo = _FakeRepo();
      final uc = UploadListingMedia(repo);
      final result = await uc(const UploadListingMediaParams(
        listingId: 'l1',
        filePaths: ['/path/a.jpg'],
        isVideo: false,
      ));
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (urls) => expect(urls, hasLength(1)));
    });

    test('passes correct params to repository', () async {
      final repo = _FakeRepo();
      final uc = UploadListingMedia(repo);
      await uc(const UploadListingMediaParams(
        listingId: 'l1',
        filePaths: ['/a.jpg', '/b.jpg'],
        isVideo: true,
      ));
      expect(repo.lastUploadParams?.listingId, 'l1');
      expect(repo.lastUploadParams?.filePaths, hasLength(2));
      expect(repo.lastUploadParams?.isVideo, isTrue);
    });

    test('propagates Left on failure', () async {
      final uc =
          UploadListingMedia(_FakeRepo(upload: const Left(NetworkFailure())));
      final result = await uc(const UploadListingMediaParams(
        listingId: 'l1',
        filePaths: ['/a.jpg'],
        isVideo: false,
      ));
      expect(result, const Left(NetworkFailure()));
    });
  });

  group('DeleteListingMedia', () {
    test('passes correct listingId and mediaId to repository', () async {
      final repo = _FakeRepo();
      final uc = DeleteListingMedia(repo);
      await uc(
          const DeleteListingMediaParams(listingId: 'l1', mediaId: 'media-42'));
      expect(repo.lastDeleteListingId, 'l1');
      expect(repo.lastDeleteMediaId, 'media-42');
    });

    test('returns Right(null) on success', () async {
      final uc = DeleteListingMedia(_FakeRepo());
      final result = await uc(
          const DeleteListingMediaParams(listingId: 'l1', mediaId: 'media-42'));
      expect(result.isRight(), isTrue);
    });

    test('propagates Left on failure', () async {
      final uc =
          DeleteListingMedia(_FakeRepo(delete: const Left(NetworkFailure())));
      final result = await uc(
          const DeleteListingMediaParams(listingId: 'l1', mediaId: 'media-42'));
      expect(result, const Left(NetworkFailure()));
    });

    test('treats different listingId/mediaId combinations independently',
        () async {
      final repo = _FakeRepo();
      final uc = DeleteListingMedia(repo);

      await uc(
          const DeleteListingMediaParams(listingId: 'l-A', mediaId: 'm-1'));
      expect(repo.lastDeleteListingId, 'l-A');
      expect(repo.lastDeleteMediaId, 'm-1');

      await uc(
          const DeleteListingMediaParams(listingId: 'l-B', mediaId: 'm-2'));
      expect(repo.lastDeleteListingId, 'l-B');
      expect(repo.lastDeleteMediaId, 'm-2');
    });
  });

  group('DeleteListingMediaParams', () {
    test('stores listingId and mediaId', () {
      const params =
          DeleteListingMediaParams(listingId: 'l1', mediaId: 'media-99');
      expect(params.listingId, 'l1');
      expect(params.mediaId, 'media-99');
    });
  });
}
