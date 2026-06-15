import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/owner/add_listing/data/datasources/add_listing_remote_data_source.dart';
import 'package:flutter_app/features/owner/add_listing/data/models/created_listing_model.dart';
import 'package:flutter_app/features/owner/add_listing/data/repositories/add_listing_repository_impl.dart';
import 'package:flutter_app/features/owner/add_listing/domain/entities/add_listing_draft_entity.dart';
import 'package:flutter_app/features/owner/add_listing/domain/entities/created_listing_entity.dart';

// ─── Fake datasource ─────────────────────────────────────────────────────────

class _FakeDatasource implements AddListingRemoteDataSource {
  CreatedListingModel? createResult;
  List<String>? uploadResult;
  Map<String, dynamic>? aiResult;

  bool throwDio = false;
  bool throwGeneric = false;

  // captures for assertions
  String? lastDeleteListingId;
  String? lastDeleteMediaId;
  String? lastUploadListingId;
  List<String>? lastUploadPaths;
  bool? lastUploadIsVideo;

  

  @override
  Future<CreatedListingModel> createListing(AddListingDraftEntity draft) async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('oops');
    return createResult!;
  }

  @override
  Future<List<String>> uploadMedia({
    required String listingId,
    required List<String> filePaths,
    required bool isVideo,
  }) async {
    lastUploadListingId = listingId;
    lastUploadPaths = filePaths;
    lastUploadIsVideo = isVideo;
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('oops');
    return uploadResult!;
  }

  @override
  Future<void> deleteMedia({
    required String listingId,
    required String mediaId,
  }) async {
    lastDeleteListingId = listingId;
    lastDeleteMediaId = mediaId;
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('oops');
  }

  @override
  Future<Map<String, dynamic>> generateAiContent(
      AddListingDraftEntity draft) async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('oops');
    return aiResult!;
  }
}

// ─── Helper ──────────────────────────────────────────────────────────────────

CreatedListingModel _createdListing() => CreatedListingModel.fromJson(const {
      'id': 'new-1',
      'title': 'Test',
      'status': 'pending',
    });

// ─── Tests ───────────────────────────────────────────────────────────────────

void main() {
  late _FakeDatasource ds;
  late AddListingRepositoryImpl repo;

  setUp(() {
    ds = _FakeDatasource();
    repo = AddListingRepositoryImpl(remoteDataSource: ds);
  });

  // ── createListing ─────────────────────────────────────────────────────────

  group('createListing', () {
    test('returns Right(CreatedListingEntity) on success', () async {
      ds.createResult = _createdListing();
      final result = await repo.createListing(const AddListingDraftEntity());
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (l) {
        expect(l.id, 'new-1');
        expect(l.moderationStatus, ModerationStatus.pending);
      });
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      ds.throwDio = true;
      final result = await repo.createListing(const AddListingDraftEntity());
      expect(result.isLeft(), isTrue);
      result.fold(
        (f) => expect(f, isA<NetworkFailure>()),
        (_) => fail('expected left'),
      );
    });

    test('returns Left(NetworkFailure) on generic exception', () async {
      ds.throwGeneric = true;
      final result = await repo.createListing(const AddListingDraftEntity());
      expect(result.isLeft(), isTrue);
    });
  });

  // ── uploadMedia ──────────────────────────────────────────────────────────

  group('uploadMedia', () {
    test('returns Right(urls) on success', () async {
      ds.uploadResult = ['https://cdn.test/a.jpg'];
      final result = await repo.uploadMedia(
        listingId: 'l1',
        filePaths: ['/local/a.jpg'],
        isVideo: false,
      );
      expect(result.isRight(), isTrue);
      result.fold(
          (_) {}, (urls) => expect(urls, contains('https://cdn.test/a.jpg')));
    });

    test('passes correct params to datasource', () async {
      ds.uploadResult = [];
      await repo.uploadMedia(
        listingId: 'l1',
        filePaths: ['/a.jpg', '/b.jpg'],
        isVideo: true,
      );
      expect(ds.lastUploadListingId, 'l1');
      expect(ds.lastUploadPaths, hasLength(2));
      expect(ds.lastUploadIsVideo, isTrue);
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      ds.throwDio = true;
      final result = await repo.uploadMedia(
          listingId: 'l1', filePaths: [], isVideo: false);
      expect(result.isLeft(), isTrue);
    });

    test('returns Left(NetworkFailure) on generic exception', () async {
      ds.throwGeneric = true;
      final result = await repo.uploadMedia(
          listingId: 'l1', filePaths: [], isVideo: false);
      expect(result.isLeft(), isTrue);
    });
  });

  // ── deleteMedia ──────────────────────────────────────────────────────────

  group('deleteMedia', () {
    test('returns Right(null) on success', () async {
      final result =
          await repo.deleteMedia(listingId: 'l1', mediaId: 'media-42');
      expect(result.isRight(), isTrue);
    });

    test('passes correct listingId and mediaId to datasource', () async {
      await repo.deleteMedia(listingId: 'l1', mediaId: 'media-99');
      expect(ds.lastDeleteListingId, 'l1');
      expect(ds.lastDeleteMediaId, 'media-99');
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      ds.throwDio = true;
      final result =
          await repo.deleteMedia(listingId: 'l1', mediaId: 'media-42');
      expect(result.isLeft(), isTrue);
      result.fold(
        (f) => expect(f, isA<NetworkFailure>()),
        (_) => fail('expected left'),
      );
    });

    test('returns Left(NetworkFailure) on generic exception', () async {
      ds.throwGeneric = true;
      final result =
          await repo.deleteMedia(listingId: 'l1', mediaId: 'media-42');
      expect(result.isLeft(), isTrue);
    });

    test('Right is returned even when mediaId is different each call',
        () async {
      final r1 = await repo.deleteMedia(listingId: 'l1', mediaId: 'm1');
      final r2 = await repo.deleteMedia(listingId: 'l1', mediaId: 'm2');
      expect(r1.isRight(), isTrue);
      expect(r2.isRight(), isTrue);
      expect(ds.lastDeleteMediaId, 'm2');
    });
  });

  // ── generateAiContent ────────────────────────────────────────────────────

  group('generateAiContent', () {
    test('returns Right(map) on success', () async {
      ds.aiResult = {'description': 'Nice spacious flat'};
      final result =
          await repo.generateAiContent(const AddListingDraftEntity());
      result.fold(
        (_) => fail('expected right'),
        (m) => expect(m['description'], 'Nice spacious flat'),
      );
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      ds.throwDio = true;
      final result =
          await repo.generateAiContent(const AddListingDraftEntity());
      expect(result.isLeft(), isTrue);
    });
  });
}
