import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/owner/domain/entities/owner_analytics_entity.dart';
import 'package:flutter_app/features/owner/domain/entities/owner_buyer_interest_entity.dart';
import 'package:flutter_app/features/owner/domain/entities/owner_listing_entity.dart';
import 'package:flutter_app/features/owner/domain/entities/owner_listing_status.dart';
import 'package:flutter_app/features/owner/domain/entities/owner_profile.dart';
import 'package:flutter_app/features/owner/domain/repositories/owner_dashboard_repository.dart';
import 'package:flutter_app/features/owner/domain/usecases/boost_owner_listing.dart';
import 'package:flutter_app/features/owner/domain/usecases/delete_owner_profile.dart';
import 'package:flutter_app/features/owner/domain/usecases/get_owner_analytics.dart';
import 'package:flutter_app/features/owner/domain/usecases/get_owner_interests.dart';
import 'package:flutter_app/features/owner/domain/usecases/get_owner_listings.dart';
import 'package:flutter_app/features/owner/domain/usecases/get_owner_profile.dart';
import 'package:flutter_app/features/owner/domain/usecases/update_owner_profile.dart';
import 'package:flutter_app/features/owner/presentation/bloc/owner_dashboard_bloc.dart';

// ─── Fakes ──────────────────────────────────────────────────────────────────

class _FakeGetProfile implements GetOwnerProfile {
  Either<Failure, OwnerProfile>? result;
  _FakeGetProfile([this.result]);

  @override
  Future<Either<Failure, OwnerProfile>> call(NoParams params) async =>
      result ?? Right(_profile());

  @override
  OwnerDashboardRepository get repository => throw UnimplementedError();
}

class _FakeUpdateProfile implements UpdateOwnerProfile {
  Either<Failure, OwnerProfile>? result;
  _FakeUpdateProfile([this.result]);

  @override
  Future<Either<Failure, OwnerProfile>> call(
          UpdateOwnerProfileParams params) async =>
      result ?? Right(_profile());

  @override
  OwnerDashboardRepository get repository => throw UnimplementedError();
}

class _FakeDeleteProfile implements DeleteOwnerProfile {
  Either<Failure, void>? result;
  _FakeDeleteProfile([this.result]);

  @override
  Future<Either<Failure, void>> call(NoParams params) async =>
      result ?? const Right(null);

  @override
  OwnerDashboardRepository get repository => throw UnimplementedError();
}

class _FakeGetListings implements GetOwnerListings {
  Either<Failure, List<OwnerListingEntity>>? result;
  _FakeGetListings([this.result]);

  @override
  Future<Either<Failure, List<OwnerListingEntity>>> call(
          NoParams params) async =>
      result ?? Right([_listing()]);

  @override
  OwnerDashboardRepository get repository => throw UnimplementedError();
}

class _FakeGetInterests implements GetOwnerInterests {
  Either<Failure, List<OwnerBuyerInterestEntity>>? result;
  _FakeGetInterests([this.result]);

  @override
  Future<Either<Failure, List<OwnerBuyerInterestEntity>>> call(
          NoParams params) async =>
      result ?? Right([_interest()]);

  @override
  OwnerDashboardRepository get repository => throw UnimplementedError();
}

class _FakeGetAnalytics implements GetOwnerAnalytics {
  Either<Failure, OwnerAnalyticsEntity>? result;
  _FakeGetAnalytics([this.result]);

  @override
  Future<Either<Failure, OwnerAnalyticsEntity>> call(NoParams params) async =>
      result ?? Right(_analytics());

  @override
  OwnerDashboardRepository get repository => throw UnimplementedError();
}

class _FakeBoostListing implements BoostOwnerListing {
  Either<Failure, void>? result;
  String? lastId;
  _FakeBoostListing([this.result]);

  @override
  Future<Either<Failure, void>> call(String listingId) async {
    lastId = listingId;
    return result ?? const Right(null);
  }

  @override
  OwnerDashboardRepository get repository => throw UnimplementedError();
}

// ─── Fixtures ────────────────────────────────────────────────────────────────

OwnerProfile _profile() => OwnerProfile(
      id: 'p1',
      name: 'Alice Owner',
      email: 'alice@owner.com',
      phone: '9999999999',
      role: 'owner',
      isVerified: true,
      isActive: true,
      avatar: '',
      createdAt: DateTime(2023),
      updatedAt: DateTime(2024),
      listingCount: 3,
    );

OwnerListingEntity _listing() => const OwnerListingEntity(
      id: 'l1',
      title: 'My Apartment',
      locality: 'Jubilee Hills',
      city: 'Hyderabad',
      price: 20000,
      imageUrl: '',
      bedrooms: 2,
      areaSqft: 1000,
      interestedBuyersCount: 5,
      isBoosted: false,
      status: OwnerListingStatus.approved,
    );

OwnerBuyerInterestEntity _interest() => const OwnerBuyerInterestEntity(
      id: 'i1',
      buyerName: 'Bob',
      listingId: 'l1',
      listingTitle: 'My Apartment',
      phone: '8888888888',
      email: 'bob@test.com',
      budget: '25k',
      note: '',
    );

OwnerAnalyticsEntity _analytics() => const OwnerAnalyticsEntity(
      totalListings: 3,
      totalInterestedBuyers: 10,
      totalViews: 200,
      totalLeads: 12,
      leadConversionRate: 0.6,
      boostedListings: 1,
      averageResponseMinutes: 45,
      statusBreakdown: {OwnerListingStatus.approved: 2},
    );

OwnerDashboardBloc _buildBloc({
  Either<Failure, OwnerProfile>? profile,
  Either<Failure, List<OwnerListingEntity>>? listings,
  Either<Failure, List<OwnerBuyerInterestEntity>>? interests,
  Either<Failure, OwnerAnalyticsEntity>? analytics,
  Either<Failure, void>? boost,
  Either<Failure, void>? delete,
  Either<Failure, OwnerProfile>? update,
}) {
  return OwnerDashboardBloc(
    getOwnerProfile: _FakeGetProfile(profile),
    updateOwnerProfile: _FakeUpdateProfile(update),
    deleteOwnerProfile: _FakeDeleteProfile(delete),
    getOwnerListings: _FakeGetListings(listings),
    getOwnerInterests: _FakeGetInterests(interests),
    getOwnerAnalytics: _FakeGetAnalytics(analytics),
    boostOwnerListing: _FakeBoostListing(boost),
  );
}

void main() {
  group('OwnerDashboardBloc', () {
    test('initial state is OwnerDashboardState.initial', () {
      final bloc = _buildBloc();
      expect(bloc.state.status, OwnerDashboardStatus.initial);
      expect(bloc.state.listings, isEmpty);
      expect(bloc.state.hasData, isFalse);
      bloc.close();
    });

    group('OwnerDashboardStarted', () {
      blocTest<OwnerDashboardBloc, OwnerDashboardState>(
        'emits [loading, loaded] on success',
        build: _buildBloc,
        act: (b) => b.add(const OwnerDashboardStarted()),
        expect: () => [
          predicate<OwnerDashboardState>(
              (s) => s.status == OwnerDashboardStatus.loading),
          predicate<OwnerDashboardState>((s) =>
              s.status == OwnerDashboardStatus.loaded &&
              s.listings.isNotEmpty &&
              s.interests.isNotEmpty &&
              s.analytics != null &&
              s.profile != null),
        ],
      );

      blocTest<OwnerDashboardBloc, OwnerDashboardState>(
        'emits failure when listings fail',
        build: () => _buildBloc(listings: const Left(NetworkFailure())),
        act: (b) => b.add(const OwnerDashboardStarted()),
        expect: () => [
          predicate<OwnerDashboardState>(
              (s) => s.status == OwnerDashboardStatus.loading),
          predicate<OwnerDashboardState>(
              (s) => s.status == OwnerDashboardStatus.failure),
        ],
      );
    });

    group('OwnerDashboardRefreshed', () {
      blocTest<OwnerDashboardBloc, OwnerDashboardState>(
        'loads data without emitting loading state',
        build: _buildBloc,
        act: (b) => b.add(const OwnerDashboardRefreshed()),
        expect: () => [
          predicate<OwnerDashboardState>(
              (s) => s.status == OwnerDashboardStatus.loaded),
        ],
      );
    });

    group('OwnerDashboardStatusFilterChanged', () {
      blocTest<OwnerDashboardBloc, OwnerDashboardState>(
        'updates selectedStatus',
        build: _buildBloc,
        act: (b) => b.add(const OwnerDashboardStatusFilterChanged(
            OwnerListingStatus.pending)),
        expect: () => [
          predicate<OwnerDashboardState>(
              (s) => s.selectedStatus == OwnerListingStatus.pending),
        ],
      );
    });

    group('filteredListings', () {
      test('returns all listings when selectedStatus is null', () async {
        final bloc = _buildBloc();
        bloc.add(const OwnerDashboardStarted());
        await Future.delayed(const Duration(milliseconds: 50));
        expect(bloc.state.filteredListings.length,
            equals(bloc.state.listings.length));
        await bloc.close();
      });
    });

    group('OwnerDashboardBoostRequested', () {
      blocTest<OwnerDashboardBloc, OwnerDashboardState>(
        'emits success message on boost success',
        build: _buildBloc,
        act: (b) async {
          b.add(const OwnerDashboardStarted());
          await Future.delayed(const Duration(milliseconds: 10));
          b.add(const OwnerDashboardBoostRequested('l1'));
        },
        expect: () => [
          predicate<OwnerDashboardState>(
              (s) => s.status == OwnerDashboardStatus.loading),
          predicate<OwnerDashboardState>(
              (s) => s.status == OwnerDashboardStatus.loaded),
          predicate<OwnerDashboardState>(
              (s) => s.boostingListingIds.contains('l1')),
          predicate<OwnerDashboardState>(
              (s) => s.message != null && !s.boostingListingIds.contains('l1')),
          predicate<OwnerDashboardState>(
              (s) => s.status == OwnerDashboardStatus.loaded),
        ],
      );

      blocTest<OwnerDashboardBloc, OwnerDashboardState>(
        'emits failure message on boost error',
        build: () => _buildBloc(boost: const Left(NetworkFailure())),
        act: (b) async {
          b.add(const OwnerDashboardStarted());
          await Future.delayed(const Duration(milliseconds: 10));
          b.add(const OwnerDashboardBoostRequested('l1'));
        },
        expect: () => [
          predicate<OwnerDashboardState>(
              (s) => s.status == OwnerDashboardStatus.loading),
          predicate<OwnerDashboardState>(
              (s) => s.status == OwnerDashboardStatus.loaded),
          predicate<OwnerDashboardState>(
              (s) => s.boostingListingIds.contains('l1')),
          predicate<OwnerDashboardState>((s) =>
              s.status == OwnerDashboardStatus.failure &&
              !s.boostingListingIds.contains('l1')),
        ],
      );
    });

    group('OwnerProfileUpdateRequested', () {
      blocTest<OwnerDashboardBloc, OwnerDashboardState>(
        'emits loaded with updated profile on success',
        build: _buildBloc,
        act: (b) =>
            b.add(const OwnerProfileUpdateRequested({'name': 'New Name'})),
        expect: () => [
          predicate<OwnerDashboardState>(
              (s) => s.status == OwnerDashboardStatus.loading),
          predicate<OwnerDashboardState>((s) =>
              s.status == OwnerDashboardStatus.loaded &&
              s.profile != null &&
              s.message != null),
        ],
      );

      blocTest<OwnerDashboardBloc, OwnerDashboardState>(
        'emits failure when profile update fails',
        build: () => _buildBloc(update: const Left(NetworkFailure())),
        act: (b) => b.add(const OwnerProfileUpdateRequested({'name': 'x'})),
        expect: () => [
          predicate<OwnerDashboardState>(
              (s) => s.status == OwnerDashboardStatus.loading),
          predicate<OwnerDashboardState>(
              (s) => s.status == OwnerDashboardStatus.failure),
        ],
      );
    });

    group('OwnerProfileDeleteRequested', () {
      blocTest<OwnerDashboardBloc, OwnerDashboardState>(
        'emits loaded with null profile on success',
        build: _buildBloc,
        act: (b) => b.add(const OwnerProfileDeleteRequested()),
        expect: () => [
          predicate<OwnerDashboardState>(
              (s) => s.status == OwnerDashboardStatus.loading),
          predicate<OwnerDashboardState>((s) =>
              s.status == OwnerDashboardStatus.loaded && s.profile == null),
        ],
      );

      blocTest<OwnerDashboardBloc, OwnerDashboardState>(
        'emits failure when delete fails',
        build: () => _buildBloc(delete: const Left(NetworkFailure())),
        act: (b) => b.add(const OwnerProfileDeleteRequested()),
        expect: () => [
          predicate<OwnerDashboardState>(
              (s) => s.status == OwnerDashboardStatus.loading),
          predicate<OwnerDashboardState>(
              (s) => s.status == OwnerDashboardStatus.failure),
        ],
      );
    });

    group('OwnerDashboardMessageCleared', () {
      blocTest<OwnerDashboardBloc, OwnerDashboardState>(
        'clears message',
        build: _buildBloc,
        seed: () =>
            const OwnerDashboardState.initial().copyWith(message: 'msg'),
        act: (b) => b.add(const OwnerDashboardMessageCleared()),
        expect: () => [
          predicate<OwnerDashboardState>((s) => s.message == null),
        ],
      );
    });
  });

  group('OwnerListingStatus extensions', () {
    test('label returns readable string', () {
      expect(OwnerListingStatus.approved.label, 'Approved');
      expect(OwnerListingStatus.draft.label, 'Draft');
      expect(OwnerListingStatus.rented.label, 'Rented');
    });

    test('isActive is correct for each status', () {
      expect(OwnerListingStatus.approved.isActive, isTrue);
      expect(OwnerListingStatus.pending.isActive, isTrue);
      expect(OwnerListingStatus.draft.isActive, isFalse);
      expect(OwnerListingStatus.flagged.isActive, isFalse);
    });

    test('ownerListingStatusFromApiValue parses correctly', () {
      expect(ownerListingStatusFromApiValue('approved'),
          OwnerListingStatus.approved);
      expect(ownerListingStatusFromApiValue('active'),
          OwnerListingStatus.approved);
      expect(
          ownerListingStatusFromApiValue('rented'), OwnerListingStatus.rented);
      expect(ownerListingStatusFromApiValue('sold'), OwnerListingStatus.rented);
      expect(ownerListingStatusFromApiValue('flagged'),
          OwnerListingStatus.flagged);
      expect(ownerListingStatusFromApiValue('unknown'),
          OwnerListingStatus.pending);
    });
  });
}
