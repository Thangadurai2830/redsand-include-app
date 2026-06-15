import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/seller/presentation/bloc/seller_dashboard_bloc.dart';

import '../../test_fixtures.dart';

void main() {
  late SellerDashboardBloc bloc;
  late FakeGetSellerListings fakeGetListings;
  late FakeGetSellerInquiries fakeGetInquiries;
  late FakeGetSellerAnalytics fakeGetAnalytics;
  late FakeFeatureSellerListing fakeFeatureListing;

  setUp(() {
    fakeGetListings = FakeGetSellerListings(
      Right([getSampleSellerListing()]),
    );
    fakeGetInquiries = FakeGetSellerInquiries(
      Right([getSampleSellerInquiry()]),
    );
    fakeGetAnalytics = FakeGetSellerAnalytics(
      Right(getSampleSellerAnalytics()),
    );
    fakeFeatureListing = FakeFeatureSellerListing(
      const Right(null),
    );

    bloc = SellerDashboardBloc(
      getSellerListings: fakeGetListings,
      getSellerInquiries: fakeGetInquiries,
      getSellerAnalytics: fakeGetAnalytics,
      featureSellerListing: fakeFeatureListing,
    );
  });

  tearDown(() async {
    await bloc.close();
  });

  group('SellerDashboardBloc', () {
    test('initial state is SellerDashboardState.initial', () {
      expect(bloc.state.status, equals(SellerDashboardStatus.initial));
      expect(bloc.state.listings, isEmpty);
      expect(bloc.state.inquiries, isEmpty);
      expect(bloc.state.hasData, isFalse);
    });

    group('SellerDashboardStarted', () {
      blocTest<SellerDashboardBloc, SellerDashboardState>(
        'emits [loading, loaded] when data is fetched successfully',
        build: () => bloc,
        act: (bloc) => bloc.add(const SellerDashboardStarted()),
        expect: () => [
          predicate<SellerDashboardState>(
            (state) =>
                state.status == SellerDashboardStatus.loading && !state.hasData,
          ),
          predicate<SellerDashboardState>(
            (state) =>
                state.status == SellerDashboardStatus.loaded &&
                state.listings.isNotEmpty &&
                state.inquiries.isNotEmpty &&
                state.analytics != null,
          ),
        ],
      );

      blocTest<SellerDashboardBloc, SellerDashboardState>(
        'emits [loading, failure] when data fetch fails',
        build: () => SellerDashboardBloc(
          getSellerListings: FakeGetSellerListings(
            const Left(NetworkFailure()),
          ),
          getSellerInquiries: fakeGetInquiries,
          getSellerAnalytics: fakeGetAnalytics,
          featureSellerListing: fakeFeatureListing,
        ),
        act: (bloc) => bloc.add(const SellerDashboardStarted()),
        expect: () => [
          predicate<SellerDashboardState>(
            (state) => state.status == SellerDashboardStatus.loading,
          ),
          predicate<SellerDashboardState>(
            (state) => state.status == SellerDashboardStatus.failure,
          ),
        ],
      );

      blocTest<SellerDashboardBloc, SellerDashboardState>(
        'sets hasData to true after load',
        build: () => bloc,
        act: (bloc) => bloc.add(const SellerDashboardStarted()),
        verify: (bloc) {
          expect(bloc.state.hasData, isTrue);
        },
      );
    });

    group('SellerDashboardRefreshed', () {
      blocTest<SellerDashboardBloc, SellerDashboardState>(
        'emits loaded when refreshing',
        build: () => bloc,
        seed: () => const SellerDashboardState.initial(),
        act: (bloc) => bloc.add(const SellerDashboardRefreshed()),
        expect: () => [
          predicate<SellerDashboardState>(
            (state) => state.status == SellerDashboardStatus.loaded,
          ),
        ],
      );

      blocTest<SellerDashboardBloc, SellerDashboardState>(
        'shows success message on refresh',
        build: () => bloc,
        seed: () => const SellerDashboardState.initial(),
        act: (bloc) => bloc.add(const SellerDashboardRefreshed()),
        expect: () => [
          predicate<SellerDashboardState>(
            (state) =>
                state.status == SellerDashboardStatus.loaded &&
                state.message == 'Seller dashboard refreshed',
          ),
        ],
      );
    });

    group('SellerDashboardFeatureRequested', () {
      blocTest<SellerDashboardBloc, SellerDashboardState>(
        'shows success message when listing feature is requested',
        build: () => bloc,
        seed: () => const SellerDashboardState.initial(),
        act: (bloc) =>
            bloc.add(const SellerDashboardFeatureRequested('listing-1')),
        expect: () => [
          predicate<SellerDashboardState>(
            (state) =>
                state.featuringListingIds.contains('listing-1') &&
                state.message == null,
          ),
          predicate<SellerDashboardState>(
            (state) =>
                !state.featuringListingIds.contains('listing-1') &&
                state.message == 'Listing feature request sent.',
          ),
          predicate<SellerDashboardState>(
            (state) =>
                state.status == SellerDashboardStatus.loaded &&
                state.message == 'Listing feature request sent.',
          ),
        ],
      );

      blocTest<SellerDashboardBloc, SellerDashboardState>(
        'shows error message when featuring listing fails',
        build: () => SellerDashboardBloc(
          getSellerListings: fakeGetListings,
          getSellerInquiries: fakeGetInquiries,
          getSellerAnalytics: fakeGetAnalytics,
          featureSellerListing: FakeFeatureSellerListing(
            const Left(NetworkFailure()),
          ),
        ),
        seed: () => const SellerDashboardState.initial(),
        act: (bloc) =>
            bloc.add(const SellerDashboardFeatureRequested('listing-1')),
        expect: () => [
          predicate<SellerDashboardState>(
            (state) => state.featuringListingIds.contains('listing-1'),
          ),
          predicate<SellerDashboardState>(
            (state) =>
                state.status == SellerDashboardStatus.failure &&
                state.message == 'Unable to feature the listing right now.',
          ),
        ],
      );
    });

    group('SellerDashboardMessageCleared', () {
      blocTest<SellerDashboardBloc, SellerDashboardState>(
        'clears message when event is added',
        build: () => bloc,
        seed: () => const SellerDashboardState.initial(),
        act: (bloc) => bloc.add(const SellerDashboardMessageCleared()),
        verify: (bloc) {
          expect(bloc.state.message, isNull);
        },
      );
    });

    group('Status tracking', () {
      blocTest<SellerDashboardBloc, SellerDashboardState>(
        'updates status to loaded',
        build: () => bloc,
        act: (bloc) => bloc.add(const SellerDashboardStarted()),
        expect: () => [
          predicate<SellerDashboardState>(
            (state) => state.status == SellerDashboardStatus.loading,
          ),
          predicate<SellerDashboardState>(
            (state) => state.status == SellerDashboardStatus.loaded,
          ),
        ],
      );
    });

    group('Data preservation', () {
      blocTest<SellerDashboardBloc, SellerDashboardState>(
        'preserves data when refreshing',
        build: () => bloc,
        seed: () => const SellerDashboardState.initial(),
        act: (bloc) => bloc.add(const SellerDashboardRefreshed()),
        verify: (bloc) {
          final state = bloc.state;
          expect(state.status, equals(SellerDashboardStatus.loaded));
          expect(state.listings, isNotEmpty);
        },
      );
    });
  });
}
