import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/seller/domain/entities/create_listing_params.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_listing_status.dart';
import 'package:flutter_app/features/seller/presentation/bloc/seller_listings_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_fixtures.dart';

SellerListingsBloc _buildBloc({
  FakeGetSellerListings? listings,
  FakeCreateSellerListing? create,
  FakeGetSellerListingDetail? detail,
  FakeUpdateSellerListing? update,
  FakeDeleteSellerListing? delete,
  FakeUploadSellerListingMedia? upload,
  FakeDeleteSellerListingMedia? deleteMedia,
}) {
  return SellerListingsBloc(
    getSellerListings:
        listings ?? FakeGetSellerListings(Right([getSampleSellerListing()])),
    createSellerListing: create ??
        FakeCreateSellerListing(Right(getSampleSellerListingDetail())),
    getSellerListingDetail: detail ??
        FakeGetSellerListingDetail(Right(getSampleSellerListingDetail())),
    updateSellerListing: update ??
        FakeUpdateSellerListing(Right(getSampleSellerListingDetail())),
    deleteSellerListing: delete ?? FakeDeleteSellerListing(const Right(null)),
    uploadSellerListingMedia: upload ??
        FakeUploadSellerListingMedia(Right(getSampleSellerListingDetail())),
    deleteSellerListingMedia:
        deleteMedia ?? FakeDeleteSellerListingMedia(const Right(null)),
  );
}

void main() {
  group('SellerListingsBloc', () {
    test('initial state is correct', () {
      final bloc = _buildBloc();
      expect(bloc.state.status, SellerListingsStatus.initial);
      expect(bloc.state.listings, isEmpty);
      expect(bloc.state.selectedStatus, isNull);
      bloc.close();
    });

    group('SellerListingsStarted', () {
      blocTest<SellerListingsBloc, SellerListingsState>(
        'emits [loading, loaded] on success',
        build: _buildBloc,
        act: (b) => b.add(const SellerListingsStarted()),
        expect: () => [
          predicate<SellerListingsState>(
              (s) => s.status == SellerListingsStatus.loading),
          predicate<SellerListingsState>((s) =>
              s.status == SellerListingsStatus.success && s.listings.isNotEmpty),
        ],
      );

      blocTest<SellerListingsBloc, SellerListingsState>(
        'emits [loading, failure] on network error',
        build: () => _buildBloc(
          listings: FakeGetSellerListings(const Left(NetworkFailure())),
        ),
        act: (b) => b.add(const SellerListingsStarted()),
        expect: () => [
          predicate<SellerListingsState>(
              (s) => s.status == SellerListingsStatus.loading),
          predicate<SellerListingsState>(
            (s) =>
                s.status == SellerListingsStatus.failure && s.message != null,
          ),
        ],
      );
    });

    group('SellerListingsStatusFilterChanged', () {
      blocTest<SellerListingsBloc, SellerListingsState>(
        'updates selectedStatus and filteredListings',
        build: _buildBloc,
        seed: () => SellerListingsState(
          status: SellerListingsStatus.success,
          detailStatus: SellerListingDetailStatus.initial,
          mutationStatus: SellerListingMutationStatus.idle,
          listings: [getSampleSellerListing()],
          selectedDetail: null,
          selectedStatus: null,
          deletingListingIds: const {},
          message: null,
        ),
        act: (b) => b.add(
            const SellerListingsStatusFilterChanged(SellerListingStatus.draft)),
        expect: () => [
          predicate<SellerListingsState>(
              (s) => s.selectedStatus == SellerListingStatus.draft),
        ],
      );

      blocTest<SellerListingsBloc, SellerListingsState>(
        'filteredListings returns empty when no match for selected status',
        build: _buildBloc,
        seed: () => SellerListingsState(
          status: SellerListingsStatus.success,
          detailStatus: SellerListingDetailStatus.initial,
          mutationStatus: SellerListingMutationStatus.idle,
          listings: [getSampleSellerListing()],
          selectedDetail: null,
          selectedStatus: null,
          deletingListingIds: const {},
          message: null,
        ),
        act: (b) => b.add(
            const SellerListingsStatusFilterChanged(SellerListingStatus.draft)),
        verify: (b) => expect(b.state.filteredListings, isEmpty),
      );

      blocTest<SellerListingsBloc, SellerListingsState>(
        'null status clears filter and returns all listings',
        build: _buildBloc,
        seed: () => SellerListingsState(
          status: SellerListingsStatus.success,
          detailStatus: SellerListingDetailStatus.initial,
          mutationStatus: SellerListingMutationStatus.idle,
          listings: [getSampleSellerListing()],
          selectedDetail: null,
          selectedStatus: SellerListingStatus.draft,
          deletingListingIds: const {},
          message: null,
        ),
        act: (b) => b.add(const SellerListingsStatusFilterChanged(null)),
        verify: (b) => expect(b.state.filteredListings.length, 1),
      );
    });

    group('SellerListingDetailRequested', () {
      blocTest<SellerListingsBloc, SellerListingsState>(
        'emits [loading detail, loaded detail] on success',
        build: _buildBloc,
        act: (b) => b.add(const SellerListingDetailRequested('1')),
        expect: () => [
          predicate<SellerListingsState>(
              (s) => s.detailStatus == SellerListingDetailStatus.loading),
          predicate<SellerListingsState>(
            (s) =>
                s.detailStatus == SellerListingDetailStatus.success &&
                s.selectedDetail != null,
          ),
        ],
      );

      blocTest<SellerListingsBloc, SellerListingsState>(
        'emits detail failure on error',
        build: () => _buildBloc(
          detail: FakeGetSellerListingDetail(const Left(NetworkFailure())),
        ),
        act: (b) => b.add(const SellerListingDetailRequested('1')),
        expect: () => [
          predicate<SellerListingsState>(
              (s) => s.detailStatus == SellerListingDetailStatus.loading),
          predicate<SellerListingsState>(
            (s) => s.detailStatus == SellerListingDetailStatus.failure,
          ),
        ],
      );
    });

    group('SellerListingCreateRequested', () {
      const params = CreateListingParams(
        purpose: SellerListingPurpose.sale,
        type: SellerPropertyType.apartment,
        area: 900,
        description: 'desc',
        address: 'Kondapur, Hyderabad',
        city: 'Hyderabad',
        locality: 'Kondapur',
        lat: 17.4,
        lng: 78.5,
        bhk: 2,
        price: 3000000,
      );

      blocTest<SellerListingsBloc, SellerListingsState>(
        'emits saving → success on create',
        build: _buildBloc,
        act: (b) => b.add(const SellerListingCreateRequested(params)),
        expect: () => [
          predicate<SellerListingsState>(
              (s) => s.mutationStatus == SellerListingMutationStatus.saving),
          predicate<SellerListingsState>(
            (s) =>
                s.mutationStatus == SellerListingMutationStatus.success &&
                s.message != null,
          ),
          anything,
        ],
      );

      blocTest<SellerListingsBloc, SellerListingsState>(
        'emits idle with error message on create failure',
        build: () => _buildBloc(
          create: FakeCreateSellerListing(const Left(NetworkFailure())),
        ),
        act: (b) => b.add(const SellerListingCreateRequested(params)),
        expect: () => [
          predicate<SellerListingsState>(
              (s) => s.mutationStatus == SellerListingMutationStatus.saving),
          predicate<SellerListingsState>(
            (s) =>
                s.mutationStatus == SellerListingMutationStatus.idle &&
                s.message != null,
          ),
        ],
      );
    });

    group('SellerListingUpdateRequested', () {
      const params =
          UpdateListingParams(listingId: '1', price: 3500000);

      blocTest<SellerListingsBloc, SellerListingsState>(
        'emits saving → success on update',
        build: _buildBloc,
        act: (b) => b.add(const SellerListingUpdateRequested(params)),
        expect: () => [
          predicate<SellerListingsState>(
              (s) => s.mutationStatus == SellerListingMutationStatus.saving),
          predicate<SellerListingsState>(
            (s) =>
                s.mutationStatus == SellerListingMutationStatus.success &&
                s.message != null,
          ),
          anything,
        ],
      );

      blocTest<SellerListingsBloc, SellerListingsState>(
        'emits idle with error on update failure',
        build: () => _buildBloc(
          update: FakeUpdateSellerListing(const Left(NetworkFailure())),
        ),
        act: (b) => b.add(const SellerListingUpdateRequested(params)),
        expect: () => [
          predicate<SellerListingsState>(
              (s) => s.mutationStatus == SellerListingMutationStatus.saving),
          predicate<SellerListingsState>(
            (s) =>
                s.mutationStatus == SellerListingMutationStatus.idle &&
                s.message != null,
          ),
        ],
      );
    });

    group('SellerListingDeleteRequested', () {
      blocTest<SellerListingsBloc, SellerListingsState>(
        'removes listing from list on delete success',
        build: _buildBloc,
        seed: () => SellerListingsState(
          status: SellerListingsStatus.success,
          detailStatus: SellerListingDetailStatus.initial,
          mutationStatus: SellerListingMutationStatus.idle,
          listings: [getSampleSellerListing()],
          selectedDetail: null,
          selectedStatus: null,
          deletingListingIds: const {},
          message: null,
        ),
        act: (b) => b.add(const SellerListingDeleteRequested('1')),
        verify: (b) {
          expect(b.state.listings.any((l) => l.id == '1'), isFalse);
        },
      );

      blocTest<SellerListingsBloc, SellerListingsState>(
        'adds listingId to deletingListingIds while in-flight',
        build: _buildBloc,
        act: (b) => b.add(const SellerListingDeleteRequested('1')),
        expect: () => [
          predicate<SellerListingsState>(
              (s) => s.deletingListingIds.contains('1')),
          predicate<SellerListingsState>(
              (s) => !s.deletingListingIds.contains('1')),
        ],
      );

      blocTest<SellerListingsBloc, SellerListingsState>(
        'emits error message on delete failure',
        build: () => _buildBloc(
          delete: FakeDeleteSellerListing(const Left(NetworkFailure())),
        ),
        act: (b) => b.add(const SellerListingDeleteRequested('1')),
        verify: (b) => expect(b.state.message, isNotNull),
      );
    });

    group('SellerListingMediaUploadRequested', () {
      blocTest<SellerListingsBloc, SellerListingsState>(
        'emits saving → success on media upload',
        build: _buildBloc,
        act: (b) => b.add(const SellerListingMediaUploadRequested(
          UploadListingMediaParams(listingId: '1', filePath: '/tmp/photo.jpg'),
        )),
        expect: () => [
          predicate<SellerListingsState>(
              (s) => s.mutationStatus == SellerListingMutationStatus.saving),
          predicate<SellerListingsState>(
            (s) =>
                s.mutationStatus == SellerListingMutationStatus.success &&
                s.message != null,
          ),
        ],
      );

      blocTest<SellerListingsBloc, SellerListingsState>(
        'emits error on media upload failure',
        build: () => _buildBloc(
          upload: FakeUploadSellerListingMedia(const Left(NetworkFailure())),
        ),
        act: (b) => b.add(const SellerListingMediaUploadRequested(
          UploadListingMediaParams(listingId: '1', filePath: '/tmp/photo.jpg'),
        )),
        verify: (b) {
          expect(b.state.mutationStatus, SellerListingMutationStatus.idle);
          expect(b.state.message, isNotNull);
        },
      );
    });

    group('SellerListingMediaDeleteRequested', () {
      blocTest<SellerListingsBloc, SellerListingsState>(
        'emits saving → success on media delete',
        build: _buildBloc,
        act: (b) => b.add(const SellerListingMediaDeleteRequested(
          DeleteListingMediaParams(listingId: '1', mediaId: 'm-1'),
        )),
        expect: () => [
          predicate<SellerListingsState>(
              (s) => s.mutationStatus == SellerListingMutationStatus.saving),
          predicate<SellerListingsState>(
            (s) =>
                s.mutationStatus == SellerListingMutationStatus.success &&
                s.message != null,
          ),
        ],
      );
    });

    group('SellerListingsMessageCleared', () {
      blocTest<SellerListingsBloc, SellerListingsState>(
        'clears message',
        build: _buildBloc,
        seed: () => const SellerListingsState(
          status: SellerListingsStatus.success,
          detailStatus: SellerListingDetailStatus.initial,
          mutationStatus: SellerListingMutationStatus.idle,
          listings: [],
          selectedDetail: null,
          selectedStatus: null,
          deletingListingIds: {},
          message: 'Some message',
        ),
        act: (b) => b.add(const SellerListingsMessageCleared()),
        verify: (b) => expect(b.state.message, isNull),
      );
    });
  });
}
