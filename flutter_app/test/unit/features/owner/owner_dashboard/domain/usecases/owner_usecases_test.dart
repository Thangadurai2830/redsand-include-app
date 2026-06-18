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
import 'package:flutter_app/features/owner/domain/usecases/delete_owner_listing.dart';
import 'package:flutter_app/features/owner/domain/usecases/delete_owner_profile.dart';
import 'package:flutter_app/features/owner/domain/usecases/get_owner_analytics.dart';
import 'package:flutter_app/features/owner/domain/usecases/get_owner_interests.dart';
import 'package:flutter_app/features/owner/domain/usecases/get_owner_listing.dart';
import 'package:flutter_app/features/owner/domain/usecases/get_owner_listings.dart';
import 'package:flutter_app/features/owner/domain/usecases/get_owner_profile.dart';
import 'package:flutter_app/features/owner/domain/usecases/update_owner_listing.dart';
import 'package:flutter_app/features/owner/domain/usecases/update_owner_listing_status.dart';
import 'package:flutter_app/features/owner/domain/usecases/update_owner_profile.dart';

// ─── Fake repository ─────────────────────────────────────────────────────────

class _FakeRepo implements OwnerDashboardRepository {
  final Either<Failure, OwnerProfile> profileResult;
  final Either<Failure, List<OwnerListingEntity>> listingsResult;
  final Either<Failure, OwnerListingEntity> listingResult;
  final Either<Failure, List<OwnerBuyerInterestEntity>> interestsResult;
  final Either<Failure, OwnerAnalyticsEntity> analyticsResult;
  final Either<Failure, void> voidResult;

  String? lastBoostId;
  String? lastDeleteId;
  String? lastGetListingId;
  UpdateOwnerListingParams? lastUpdateParams;
  UpdateOwnerListingStatusParams? lastUpdateStatusParams;

  _FakeRepo({
    Either<Failure, OwnerProfile>? profile,
    Either<Failure, List<OwnerListingEntity>>? listings,
    Either<Failure, OwnerListingEntity>? listing,
    Either<Failure, List<OwnerBuyerInterestEntity>>? interests,
    Either<Failure, OwnerAnalyticsEntity>? analytics,
    Either<Failure, void>? voidRes,
  })  : profileResult = profile ?? Right(_profile()),
        listingsResult = listings ?? Right([_listing()]),
        listingResult = listing ?? Right(_listing()),
        interestsResult = interests ?? Right([_interest()]),
        analyticsResult = analytics ?? Right(_analytics()),
        voidResult = voidRes ?? const Right(null);

  @override
  Future<Either<Failure, OwnerProfile>> getProfile() async => profileResult;

  @override
  Future<Either<Failure, OwnerProfile>> updateProfile(
          Map<String, dynamic> fields) async =>
      profileResult;

  @override
  Future<Either<Failure, void>> deleteProfile() async => voidResult;

  @override
  Future<Either<Failure, List<OwnerListingEntity>>> getListings() async =>
      listingsResult;

  @override
  Future<Either<Failure, OwnerListingEntity>> getListing(
      String listingId) async {
    lastGetListingId = listingId;
    return listingResult;
  }

  @override
  Future<Either<Failure, List<OwnerBuyerInterestEntity>>>
      getInterests() async => interestsResult;

  @override
  Future<Either<Failure, OwnerAnalyticsEntity>> getAnalytics() async =>
      analyticsResult;

  @override
  Future<Either<Failure, void>> boostListing(String listingId) async {
    lastBoostId = listingId;
    return voidResult;
  }

  @override
  Future<Either<Failure, void>> deleteListing(String listingId) async {
    lastDeleteId = listingId;
    return voidResult;
  }

  @override
  Future<Either<Failure, OwnerListingEntity>> updateListing(
      String listingId, Map<String, dynamic> fields) async {
    lastUpdateParams =
        UpdateOwnerListingParams(listingId: listingId, fields: fields);
    return listingResult;
  }

  @override
  Future<Either<Failure, OwnerListingEntity>> updateListingStatus(
      String listingId, OwnerListingStatus status) async {
    lastUpdateStatusParams =
        UpdateOwnerListingStatusParams(listingId: listingId, status: status);
    return listingResult;
  }

  @override
  Future<Either<Failure, OwnerListingEntity>> uploadListingMedia(
      String listingId, String filePath) async =>
      listingResult;

  @override
  Future<Either<Failure, void>> deleteListingMedia(
      String listingId, String mediaId) async =>
      voidResult;
}

// ─── Fixtures ────────────────────────────────────────────────────────────────

OwnerProfile _profile() => OwnerProfile(
      id: 'u1',
      name: 'Alice',
      email: 'a@test.com',
      phone: '9999999999',
      role: 'OWNER',
      isVerified: true,
      isActive: true,
      avatar: '',
      createdAt: DateTime(2023),
      updatedAt: DateTime(2024),
      listingCount: 2,
    );

OwnerListingEntity _listing() => const OwnerListingEntity(
      id: 'l1',
      title: 'Test',
      locality: 'Area',
      city: 'City',
      price: 20000,
      imageUrl: '',
      bedrooms: 2,
      areaSqft: 1000,
      interestedBuyersCount: 0,
      status: OwnerListingStatus.approved,
    );

OwnerBuyerInterestEntity _interest() => const OwnerBuyerInterestEntity(
      id: 'i1',
      buyerName: 'Bob',
      listingId: 'l1',
      listingTitle: 'Test',
      phone: '8888',
      email: 'b@t.com',
      budget: '20k',
      note: '',
    );

OwnerAnalyticsEntity _analytics() => const OwnerAnalyticsEntity(
      totalListings: 2,
      totalInterestedBuyers: 5,
      totalViews: 100,
      totalLeads: 5,
      leadConversionRate: 0.5,
      boostedListings: 1,
      averageResponseMinutes: 20,
      statusBreakdown: {},
    );

// ─── Tests ───────────────────────────────────────────────────────────────────

void main() {
  group('GetOwnerProfile', () {
    test('delegates to repository.getProfile', () async {
      final uc = GetOwnerProfile(_FakeRepo());
      final result = await uc(const NoParams());
      expect(result.isRight(), isTrue);
    });

    test('propagates Left on failure', () async {
      final uc =
          GetOwnerProfile(_FakeRepo(profile: const Left(NetworkFailure())));
      final result = await uc(const NoParams());
      expect(result, const Left(NetworkFailure()));
    });
  });

  group('UpdateOwnerProfile', () {
    test('delegates to repository.updateProfile', () async {
      final uc = UpdateOwnerProfile(_FakeRepo());
      final result = await uc(const UpdateOwnerProfileParams({'name': 'X'}));
      expect(result.isRight(), isTrue);
    });

    test('propagates Left on failure', () async {
      final uc =
          UpdateOwnerProfile(_FakeRepo(profile: const Left(NetworkFailure())));
      final result = await uc(const UpdateOwnerProfileParams({'name': 'X'}));
      expect(result, const Left(NetworkFailure()));
    });
  });

  group('DeleteOwnerProfile', () {
    test('returns Right(null) on success', () async {
      final uc = DeleteOwnerProfile(_FakeRepo());
      final result = await uc(const NoParams());
      expect(result.isRight(), isTrue);
    });

    test('propagates Left on failure', () async {
      final uc =
          DeleteOwnerProfile(_FakeRepo(voidRes: const Left(NetworkFailure())));
      final result = await uc(const NoParams());
      expect(result, const Left(NetworkFailure()));
    });
  });

  group('GetOwnerListings', () {
    test('returns list of listings', () async {
      final uc = GetOwnerListings(_FakeRepo());
      final result = await uc(const NoParams());
      result.fold((_) => fail('expected right'), (list) {
        expect(list, hasLength(1));
        expect(list.first.id, 'l1');
      });
    });

    test('propagates Left on failure', () async {
      final uc =
          GetOwnerListings(_FakeRepo(listings: const Left(NetworkFailure())));
      final result = await uc(const NoParams());
      expect(result, const Left(NetworkFailure()));
    });
  });

  group('GetOwnerListing', () {
    test('calls repository with correct id', () async {
      final repo = _FakeRepo();
      final uc = GetOwnerListing(repo);
      final result = await uc('l1');
      expect(result.isRight(), isTrue);
      expect(repo.lastGetListingId, 'l1');
    });

    test('returns Right(listing) with correct data', () async {
      final uc = GetOwnerListing(_FakeRepo());
      final result = await uc('l1');
      result.fold((_) => fail('expected right'), (l) => expect(l.id, 'l1'));
    });

    test('propagates Left on failure', () async {
      final uc =
          GetOwnerListing(_FakeRepo(listing: const Left(NetworkFailure())));
      final result = await uc('l1');
      expect(result, const Left(NetworkFailure()));
    });
  });

  group('GetOwnerInterests', () {
    test('returns list of interests', () async {
      final uc = GetOwnerInterests(_FakeRepo());
      final result = await uc(const NoParams());
      result.fold(
          (_) => fail('expected right'), (list) => expect(list, hasLength(1)));
    });

    test('propagates Left on failure', () async {
      final uc =
          GetOwnerInterests(_FakeRepo(interests: const Left(NetworkFailure())));
      final result = await uc(const NoParams());
      expect(result, const Left(NetworkFailure()));
    });
  });

  group('GetOwnerAnalytics', () {
    test('returns analytics entity', () async {
      final uc = GetOwnerAnalytics(_FakeRepo());
      final result = await uc(const NoParams());
      result.fold(
          (_) => fail('expected right'), (a) => expect(a.totalListings, 2));
    });

    test('propagates Left on failure', () async {
      final uc =
          GetOwnerAnalytics(_FakeRepo(analytics: const Left(NetworkFailure())));
      final result = await uc(const NoParams());
      expect(result, const Left(NetworkFailure()));
    });
  });

  group('BoostOwnerListing', () {
    test('passes listingId to repository', () async {
      final repo = _FakeRepo();
      final uc = BoostOwnerListing(repo);
      await uc('l1');
      expect(repo.lastBoostId, 'l1');
    });

    test('returns Right(null) on success', () async {
      final uc = BoostOwnerListing(_FakeRepo());
      final result = await uc('l1');
      expect(result.isRight(), isTrue);
    });

    test('propagates Left on failure', () async {
      final uc =
          BoostOwnerListing(_FakeRepo(voidRes: const Left(NetworkFailure())));
      final result = await uc('l1');
      expect(result, const Left(NetworkFailure()));
    });
  });

  group('DeleteOwnerListing', () {
    test('passes listingId to repository', () async {
      final repo = _FakeRepo();
      final uc = DeleteOwnerListing(repo);
      await uc('l1');
      expect(repo.lastDeleteId, 'l1');
    });

    test('returns Right(null) on success', () async {
      final uc = DeleteOwnerListing(_FakeRepo());
      final result = await uc('l1');
      expect(result.isRight(), isTrue);
    });

    test('propagates Left on failure', () async {
      final uc =
          DeleteOwnerListing(_FakeRepo(voidRes: const Left(NetworkFailure())));
      final result = await uc('l1');
      expect(result, const Left(NetworkFailure()));
    });
  });

  group('UpdateOwnerListing', () {
    test('passes correct params to repository', () async {
      final repo = _FakeRepo();
      final uc = UpdateOwnerListing(repo);
      await uc(const UpdateOwnerListingParams(
          listingId: 'l1', fields: {'title': 'Updated'}));
      expect(repo.lastUpdateParams?.listingId, 'l1');
      expect(repo.lastUpdateParams?.fields['title'], 'Updated');
    });

    test('returns Right(listing) on success', () async {
      final uc = UpdateOwnerListing(_FakeRepo());
      final result =
          await uc(const UpdateOwnerListingParams(listingId: 'l1', fields: {}));
      expect(result.isRight(), isTrue);
    });

    test('propagates Left on failure', () async {
      final uc =
          UpdateOwnerListing(_FakeRepo(listing: const Left(NetworkFailure())));
      final result =
          await uc(const UpdateOwnerListingParams(listingId: 'l1', fields: {}));
      expect(result, const Left(NetworkFailure()));
    });
  });

  group('UpdateOwnerListingStatus', () {
    test('passes correct params to repository', () async {
      final repo = _FakeRepo();
      final uc = UpdateOwnerListingStatus(repo);
      await uc(const UpdateOwnerListingStatusParams(
          listingId: 'l1', status: OwnerListingStatus.rented));
      expect(repo.lastUpdateStatusParams?.listingId, 'l1');
      expect(repo.lastUpdateStatusParams?.status, OwnerListingStatus.rented);
    });

    test('returns Right(listing) on success', () async {
      final uc = UpdateOwnerListingStatus(_FakeRepo());
      final result = await uc(const UpdateOwnerListingStatusParams(
          listingId: 'l1', status: OwnerListingStatus.draft));
      expect(result.isRight(), isTrue);
    });

    test('propagates Left on failure', () async {
      final uc = UpdateOwnerListingStatus(
          _FakeRepo(listing: const Left(NetworkFailure())));
      final result = await uc(const UpdateOwnerListingStatusParams(
          listingId: 'l1', status: OwnerListingStatus.approved));
      expect(result, const Left(NetworkFailure()));
    });
  });
}
