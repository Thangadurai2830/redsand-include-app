import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/owner/add_listing/domain/entities/add_listing_draft_entity.dart';
import 'package:flutter_app/features/owner/add_listing/domain/entities/created_listing_entity.dart';
import 'package:flutter_app/features/owner/add_listing/domain/repositories/add_listing_repository.dart';
import 'package:flutter_app/features/owner/add_listing/domain/usecases/create_listing.dart';
import 'package:flutter_app/features/owner/add_listing/domain/usecases/generate_ai_content.dart';
import 'package:flutter_app/features/owner/add_listing/domain/usecases/upload_listing_media.dart';
import 'package:flutter_app/features/owner/add_listing/presentation/bloc/add_listing_bloc.dart';

// ─── Fakes ──────────────────────────────────────────────────────────────────

class _FakeCreateListing implements CreateListing {
  final Either<Failure, CreatedListingEntity> result;
  _FakeCreateListing(this.result);

  @override
  Future<Either<Failure, CreatedListingEntity>> call(
          AddListingDraftEntity params) async =>
      result;

  @override
  AddListingRepository get repository => throw UnimplementedError();
}

class _FakeUploadMedia implements UploadListingMedia {
  final Either<Failure, List<String>> result;
  _FakeUploadMedia(this.result);

  @override
  Future<Either<Failure, List<String>>> call(
          UploadListingMediaParams params) async =>
      result;

  @override
  AddListingRepository get repository => throw UnimplementedError();
}

class _FakeGenerateAi implements GenerateAiContent {
  final Either<Failure, Map<String, dynamic>> result;
  _FakeGenerateAi(this.result);

  @override
  Future<Either<Failure, Map<String, dynamic>>> call(
          AddListingDraftEntity params) async =>
      result;

  @override
  AddListingRepository get repository => throw UnimplementedError();
}

const _successListing = CreatedListingEntity(
  id: 'listing-1',
  title: 'Test Listing',
  moderationStatus: ModerationStatus.approved,
);

AddListingBloc _buildBloc({
  Either<Failure, CreatedListingEntity>? create,
  Either<Failure, List<String>>? upload,
  Either<Failure, Map<String, dynamic>>? ai,
}) {
  return AddListingBloc(
    createListing: _FakeCreateListing(create ?? const Right(_successListing)),
    uploadListingMedia: _FakeUploadMedia(
        upload ?? const Right(['https://example.com/photo.jpg'])),
    generateAiContent: _FakeGenerateAi(ai ??
        const Right({
          'description': 'Nice place',
          'amenities': ['Parking']
        })),
  );
}

void main() {
  group('AddListingBloc', () {
    test('initial state is step 0 with idle status', () {
      final bloc = _buildBloc();
      expect(bloc.state.currentStep, 0);
      expect(bloc.state.status, AddListingStatus.idle);
      expect(bloc.state.isLoading, isFalse);
      bloc.close();
    });

    group('Step navigation', () {
      blocTest<AddListingBloc, AddListingState>(
        'AddListingStepAdvanced increments step',
        build: _buildBloc,
        act: (b) => b.add(const AddListingStepAdvanced()),
        expect: () => [
          predicate<AddListingState>((s) => s.currentStep == 1),
        ],
      );

      blocTest<AddListingBloc, AddListingState>(
        'AddListingStepAdvanced does not exceed step 5',
        build: _buildBloc,
        seed: () => const AddListingState(
          currentStep: 5,
          draft: AddListingDraftEntity(),
          status: AddListingStatus.idle,
        ),
        act: (b) => b.add(const AddListingStepAdvanced()),
        expect: () => [],
      );

      blocTest<AddListingBloc, AddListingState>(
        'AddListingStepBacked decrements step',
        build: _buildBloc,
        seed: () => const AddListingState(
          currentStep: 3,
          draft: AddListingDraftEntity(),
          status: AddListingStatus.idle,
        ),
        act: (b) => b.add(const AddListingStepBacked()),
        expect: () => [
          predicate<AddListingState>((s) => s.currentStep == 2),
        ],
      );

      blocTest<AddListingBloc, AddListingState>(
        'AddListingStepBacked does not go below 0',
        build: _buildBloc,
        act: (b) => b.add(const AddListingStepBacked()),
        expect: () => [],
      );

      blocTest<AddListingBloc, AddListingState>(
        'AddListingStepJumped sets step directly',
        build: _buildBloc,
        act: (b) => b.add(const AddListingStepJumped(4)),
        expect: () => [
          predicate<AddListingState>((s) => s.currentStep == 4),
        ],
      );

      blocTest<AddListingBloc, AddListingState>(
        'AddListingStepJumped ignores invalid step',
        build: _buildBloc,
        act: (b) => b.add(const AddListingStepJumped(10)),
        expect: () => [],
      );
    });

    group('Draft field updates', () {
      blocTest<AddListingBloc, AddListingState>(
        'AddListingBasicUpdated updates title in draft',
        build: _buildBloc,
        act: (b) => b.add(const AddListingBasicUpdated(title: 'My Apartment')),
        expect: () => [
          predicate<AddListingState>((s) => s.draft.title == 'My Apartment'),
        ],
      );

      blocTest<AddListingBloc, AddListingState>(
        'AddListingPriceUpdated updates rent in draft',
        build: _buildBloc,
        act: (b) => b.add(const AddListingPriceUpdated(rent: 25000)),
        expect: () => [
          predicate<AddListingState>((s) => s.draft.rent == 25000),
        ],
      );

      blocTest<AddListingBloc, AddListingState>(
        'AddListingAmenityToggled sets parking to true',
        build: _buildBloc,
        act: (b) => b.add(
            const AddListingAmenityToggled(amenityKey: 'parking', value: true)),
        expect: () => [
          predicate<AddListingState>((s) => s.draft.hasParking == true),
        ],
      );

      blocTest<AddListingBloc, AddListingState>(
        'AddListingCustomAmenityAdded appends amenity',
        build: _buildBloc,
        act: (b) => b.add(const AddListingCustomAmenityAdded('Garden')),
        expect: () => [
          predicate<AddListingState>(
              (s) => s.draft.customAmenities.contains('Garden')),
        ],
      );

      blocTest<AddListingBloc, AddListingState>(
        'AddListingCustomAmenityAdded ignores blank input',
        build: _buildBloc,
        act: (b) => b.add(const AddListingCustomAmenityAdded('  ')),
        expect: () => [],
      );

      blocTest<AddListingBloc, AddListingState>(
        'AddListingCustomAmenityRemoved removes amenity',
        build: _buildBloc,
        seed: () => const AddListingState(
          currentStep: 0,
          draft: AddListingDraftEntity(customAmenities: ['Garden', 'Pool']),
          status: AddListingStatus.idle,
        ),
        act: (b) => b.add(const AddListingCustomAmenityRemoved('Garden')),
        expect: () => [
          predicate<AddListingState>((s) =>
              !s.draft.customAmenities.contains('Garden') &&
              s.draft.customAmenities.contains('Pool')),
        ],
      );
    });

    group('Photos/Videos', () {
      blocTest<AddListingBloc, AddListingState>(
        'AddListingPhotosAdded appends paths',
        build: _buildBloc,
        act: (b) => b.add(const AddListingPhotosAdded(['/a.jpg', '/b.jpg'])),
        expect: () => [
          predicate<AddListingState>((s) =>
              s.draft.photoPaths.contains('/a.jpg') &&
              s.draft.photoPaths.contains('/b.jpg')),
        ],
      );

      blocTest<AddListingBloc, AddListingState>(
        'AddListingPhotoRemoved removes path',
        build: _buildBloc,
        seed: () => const AddListingState(
          currentStep: 0,
          draft: AddListingDraftEntity(photoPaths: ['/a.jpg', '/b.jpg']),
          status: AddListingStatus.idle,
        ),
        act: (b) => b.add(const AddListingPhotoRemoved('/a.jpg')),
        expect: () => [
          predicate<AddListingState>((s) =>
              !s.draft.photoPaths.contains('/a.jpg') &&
              s.draft.photoPaths.contains('/b.jpg')),
        ],
      );
    });

    group('AddListingSubmitted', () {
      blocTest<AddListingBloc, AddListingState>(
        'emits [loading, success] on successful submission',
        build: _buildBloc,
        act: (b) => b.add(const AddListingSubmitted()),
        expect: () => [
          predicate<AddListingState>(
              (s) => s.status == AddListingStatus.loading),
          predicate<AddListingState>((s) =>
              s.status == AddListingStatus.success &&
              s.createdListing != null &&
              s.message != null),
        ],
      );

      blocTest<AddListingBloc, AddListingState>(
        'emits [loading, failure] on submission error',
        build: () => _buildBloc(create: const Left(NetworkFailure())),
        act: (b) => b.add(const AddListingSubmitted()),
        expect: () => [
          predicate<AddListingState>(
              (s) => s.status == AddListingStatus.loading),
          predicate<AddListingState>(
              (s) => s.status == AddListingStatus.failure && s.message != null),
        ],
      );
    });

    group('AddListingReset', () {
      blocTest<AddListingBloc, AddListingState>(
        'resets to initial state',
        build: _buildBloc,
        seed: () => const AddListingState(
          currentStep: 4,
          draft: AddListingDraftEntity(title: 'Old'),
          status: AddListingStatus.success,
        ),
        act: (b) => b.add(const AddListingReset()),
        expect: () => [
          predicate<AddListingState>((s) =>
              s.currentStep == 0 &&
              s.draft.title == '' &&
              s.status == AddListingStatus.idle),
        ],
      );
    });

    group('AddListingAiDescriptionRequested', () {
      blocTest<AddListingBloc, AddListingState>(
        'emits [generatingAi, idle] with description on success',
        build: _buildBloc,
        act: (b) => b.add(const AddListingAiDescriptionRequested()),
        expect: () => [
          predicate<AddListingState>(
              (s) => s.status == AddListingStatus.generatingAi),
          predicate<AddListingState>((s) =>
              s.status == AddListingStatus.idle &&
              s.draft.aiDescription == 'Nice place'),
        ],
      );

      blocTest<AddListingBloc, AddListingState>(
        'emits failure message on AI error',
        build: () => _buildBloc(ai: const Left(NetworkFailure())),
        act: (b) => b.add(const AddListingAiDescriptionRequested()),
        expect: () => [
          predicate<AddListingState>(
              (s) => s.status == AddListingStatus.generatingAi),
          predicate<AddListingState>(
              (s) => s.status == AddListingStatus.idle && s.message != null),
        ],
      );
    });

    group('AddListingMessageCleared', () {
      blocTest<AddListingBloc, AddListingState>(
        'clears message',
        build: _buildBloc,
        seed: () => const AddListingState(
          currentStep: 0,
          draft: AddListingDraftEntity(),
          status: AddListingStatus.idle,
          message: 'some message',
        ),
        act: (b) => b.add(const AddListingMessageCleared()),
        expect: () => [
          predicate<AddListingState>((s) => s.message == null),
        ],
      );
    });
  });
}
