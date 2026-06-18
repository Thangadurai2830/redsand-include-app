import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/owner/data/datasources/owner_dashboard_remote_data_source.dart';
import 'package:flutter_app/features/owner/data/models/owner_analytics_model.dart';
import 'package:flutter_app/features/owner/data/models/owner_buyer_interest_model.dart';
import 'package:flutter_app/features/owner/data/models/owner_listing_model.dart';
import 'package:flutter_app/features/owner/data/models/owner_profile_model.dart';
import 'package:flutter_app/features/owner/data/repositories/owner_dashboard_repository_impl.dart';
import 'package:flutter_app/features/owner/domain/entities/owner_listing_status.dart';
import 'package:flutter_app/features/owner/domain/entities/owner_profile.dart';

// ─── Fake datasource ─────────────────────────────────────────────────────────

class _FakeDatasource implements OwnerDashboardRemoteDataSource {
  OwnerProfileModel? profileResult;
  List<OwnerListingModel>? listingsResult;
  OwnerListingModel? listingResult;
  List<OwnerBuyerInterestModel>? interestsResult;
  OwnerAnalyticsModel? analyticsResult;

  bool throwDio = false;
  bool throwGeneric = false;

  

  @override
  Future<OwnerProfile> getProfile() async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('unexpected');
    return profileResult!;
  }

  @override
  Future<OwnerProfile> updateProfile(Map<String, dynamic> fields) async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('unexpected');
    return profileResult!;
  }

  @override
  Future<void> deleteProfile() async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('unexpected');
  }

  @override
  Future<List<OwnerListingModel>> getListings() async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('unexpected');
    return listingsResult!;
  }

  @override
  Future<OwnerListingModel> getListing(String listingId) async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('unexpected');
    return listingResult!;
  }

  @override
  Future<List<OwnerBuyerInterestModel>> getInterests({int page = 1, int limit = 20, String? status, String? score}) async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('unexpected');
    return interestsResult!;
  }

  @override
  Future<OwnerAnalyticsModel> getAnalytics() async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('unexpected');
    return analyticsResult!;
  }

  @override
  Future<void> boostListing(String listingId) async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('unexpected');
  }

  @override
  Future<OwnerListingModel> updateListing(
      String listingId, Map<String, dynamic> fields) async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('unexpected');
    return listingResult!;
  }

  @override
  Future<OwnerListingModel> updateListingStatus(
      String listingId, String status) async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('unexpected');
    return listingResult!;
  }

  @override
  Future<void> deleteListing(String listingId) async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('unexpected');
  }

  @override
  Future<OwnerListingModel> uploadListingMedia(
      String listingId, String filePath) async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('unexpected');
    return listingResult!;
  }

  @override
  Future<void> deleteListingMedia(String listingId, String mediaId) async {
    if (throwDio) throw const NetworkFailure();
    if (throwGeneric) throw Exception('unexpected');
  }
}

// ─── Fixtures ────────────────────────────────────────────────────────────────

OwnerProfileModel _profile() => OwnerProfileModel.fromJson({
      'id': 'u1',
      'name': 'Alice',
      'email': 'alice@test.com',
      'phone': '9999999999',
      'role': 'OWNER',
      'plan': 'basic',
      'isVerified': true,
      'isActive': true,
      'avatar': '',
      'createdAt': '2023-01-01T00:00:00.000Z',
      'updatedAt': '2024-01-01T00:00:00.000Z',
      '_count': {'listings': 2},
    });

OwnerListingModel _listing() => OwnerListingModel.fromJson(const {
      'id': 'l1',
      'title': 'Test Listing',
      'locality': 'Banjara Hills',
      'city': 'Hyderabad',
      'price': 20000,
      'status': 'approved',
    });

OwnerAnalyticsModel _analytics() => OwnerAnalyticsModel.fromJson(const {
      'total_listings': 3,
      'total_leads': 10,
      'total_views': 150,
      'lead_conversion_rate': 0.5,
      'boosted_listings': 1,
      'average_response_minutes': 20,
    });

OwnerBuyerInterestModel _interest() => OwnerBuyerInterestModel.fromJson(const {
      'id': 'i1',
      'buyer': {'name': 'Bob', 'email': 'b@t.com', 'phone': '8888'},
      'listing': {'id': 'l1', 'title': 'Test Listing'},
    });

// ─── Tests ───────────────────────────────────────────────────────────────────

void main() {
  late _FakeDatasource datasource;
  late OwnerDashboardRepositoryImpl repo;

  setUp(() {
    datasource = _FakeDatasource();
    repo = OwnerDashboardRepositoryImpl(remoteDataSource: datasource);
  });

  // ── getProfile ───────────────────────────────────────────────────────────────

  group('getProfile', () {
    test('returns Right(profile) on success', () async {
      datasource.profileResult = _profile();
      final result = await repo.getProfile();
      expect(result, isA<Right>());
      expect(result.getOrElse(() => throw ''), isA<OwnerProfile>());
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      datasource.throwDio = true;
      final result = await repo.getProfile();
      expect(result, const Left(NetworkFailure()));
    });

    test('returns Left(ParseFailure) on generic exception', () async {
      datasource.throwGeneric = true;
      final result = await repo.getProfile();
      expect(result.isLeft(), isTrue);
      result.fold((f) => expect(f, isA<ParseFailure>()), (_) => fail('expected Left'));
    });
  });

  // ── updateProfile ─────────────────────────────────────────────────────────

  group('updateProfile', () {
    test('returns Right(profile) on success', () async {
      datasource.profileResult = _profile();
      final result = await repo.updateProfile({'name': 'New Name'});
      expect(result.isRight(), isTrue);
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      datasource.throwDio = true;
      final result = await repo.updateProfile({});
      expect(result, const Left(NetworkFailure()));
    });
  });

  // ── deleteProfile ─────────────────────────────────────────────────────────

  group('deleteProfile', () {
    test('returns Right(null) on success', () async {
      final result = await repo.deleteProfile();
      expect(result.isRight(), isTrue);
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      datasource.throwDio = true;
      final result = await repo.deleteProfile();
      expect(result, const Left(NetworkFailure()));
    });
  });

  // ── getListings ───────────────────────────────────────────────────────────

  group('getListings', () {
    test('returns Right(list) on success', () async {
      datasource.listingsResult = [_listing()];
      final result = await repo.getListings();
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (list) => expect(list, hasLength(1)));
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      datasource.throwDio = true;
      final result = await repo.getListings();
      expect(result, const Left(NetworkFailure()));
    });
  });

  // ── getListing ────────────────────────────────────────────────────────────

  group('getListing', () {
    test('returns Right(listing) on success', () async {
      datasource.listingResult = _listing();
      final result = await repo.getListing('l1');
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (l) => expect(l.id, 'l1'));
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      datasource.throwDio = true;
      final result = await repo.getListing('l1');
      expect(result, const Left(NetworkFailure()));
    });

    test('returns Left(ParseFailure) on generic exception', () async {
      datasource.throwGeneric = true;
      final result = await repo.getListing('l1');
      expect(result.isLeft(), isTrue);
      result.fold((f) => expect(f, isA<ParseFailure>()), (_) => fail('expected Left'));
    });
  });

  // ── getInterests ──────────────────────────────────────────────────────────

  group('getInterests', () {
    test('returns Right(list) on success', () async {
      datasource.interestsResult = [_interest()];
      final result = await repo.getInterests();
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (list) => expect(list, hasLength(1)));
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      datasource.throwDio = true;
      final result = await repo.getInterests();
      expect(result, const Left(NetworkFailure()));
    });
  });

  // ── getAnalytics ──────────────────────────────────────────────────────────

  group('getAnalytics', () {
    test('returns Right(analytics) on success', () async {
      datasource.analyticsResult = _analytics();
      final result = await repo.getAnalytics();
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (a) => expect(a.totalListings, 3));
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      datasource.throwDio = true;
      final result = await repo.getAnalytics();
      expect(result, const Left(NetworkFailure()));
    });
  });

  // ── boostListing ──────────────────────────────────────────────────────────

  group('boostListing', () {
    test('returns Right(null) on success', () async {
      final result = await repo.boostListing('l1');
      expect(result.isRight(), isTrue);
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      datasource.throwDio = true;
      final result = await repo.boostListing('l1');
      expect(result, const Left(NetworkFailure()));
    });
  });

  // ── updateListing ─────────────────────────────────────────────────────────

  group('updateListing', () {
    test('returns Right(listing) on success', () async {
      datasource.listingResult = _listing();
      final result = await repo.updateListing('l1', {'title': 'Updated'});
      expect(result.isRight(), isTrue);
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      datasource.throwDio = true;
      final result = await repo.updateListing('l1', {});
      expect(result, const Left(NetworkFailure()));
    });
  });

  // ── updateListingStatus ───────────────────────────────────────────────────

  group('updateListingStatus', () {
    test('returns Right(listing) on success', () async {
      datasource.listingResult = _listing();
      final result =
          await repo.updateListingStatus('l1', OwnerListingStatus.rented);
      expect(result.isRight(), isTrue);
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      datasource.throwDio = true;
      final result =
          await repo.updateListingStatus('l1', OwnerListingStatus.draft);
      expect(result, const Left(NetworkFailure()));
    });
  });

  // ── deleteListing ─────────────────────────────────────────────────────────

  group('deleteListing', () {
    test('returns Right(null) on success', () async {
      final result = await repo.deleteListing('l1');
      expect(result.isRight(), isTrue);
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      datasource.throwDio = true;
      final result = await repo.deleteListing('l1');
      expect(result, const Left(NetworkFailure()));
    });

    test('returns Left(ParseFailure) on generic exception', () async {
      datasource.throwGeneric = true;
      final result = await repo.deleteListing('l1');
      expect(result.isLeft(), isTrue);
      result.fold((f) => expect(f, isA<ParseFailure>()), (_) => fail('expected Left'));
    });
  });
}
