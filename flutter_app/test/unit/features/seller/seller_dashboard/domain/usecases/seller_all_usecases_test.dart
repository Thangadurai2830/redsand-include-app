import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/seller/domain/entities/create_listing_params.dart';
import 'package:flutter_app/features/seller/domain/usecases/create_seller_listing.dart';
import 'package:flutter_app/features/seller/domain/usecases/delete_seller_listing.dart';
import 'package:flutter_app/features/seller/domain/usecases/delete_seller_listing_media.dart';
import 'package:flutter_app/features/seller/domain/usecases/feature_seller_listing.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_analytics.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_inquiries.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_leads.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_listing_detail.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_listings.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_profile.dart';
import 'package:flutter_app/features/seller/domain/usecases/send_counter_offer.dart';
import 'package:flutter_app/features/seller/domain/usecases/update_seller_listing.dart';
import 'package:flutter_app/features/seller/domain/usecases/upload_seller_listing_media.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_fixtures.dart';

void main() {
  late FakeSellerDashboardRepository repo;

  setUp(() => repo = FakeSellerDashboardRepository());

  // ── GetSellerProfile ──────────────────────────────────────────────────────
  group('GetSellerProfile', () {
    test('returns profile from repository', () async {
      final uc = GetSellerProfile(repo);
      final result = await uc(const NoParams());
      expect(result.isRight(), isTrue);
      result.fold(
          (_) => fail('expected right'), (p) => expect(p.id, 'seller-1'));
    });

    test('propagates Left on failure', () async {
      repo.failureToThrow = const NetworkFailure();
      final result = await GetSellerProfile(repo)(const NoParams());
      expect(result, const Left(NetworkFailure()));
    });
  });

  // ── GetSellerListings ─────────────────────────────────────────────────────
  group('GetSellerListings', () {
    test('returns listings from repository', () async {
      final result = await GetSellerListings(repo)(const NoParams());
      expect(result.isRight(), isTrue);
      result.fold(
          (_) => fail('expected right'), (l) => expect(l.first.id, '1'));
    });

    test('propagates Left on failure', () async {
      repo.failureToThrow = const NetworkFailure();
      expect(
          (await GetSellerListings(repo)(const NoParams())).isLeft(), isTrue);
    });
  });

  // ── CreateSellerListing ───────────────────────────────────────────────────
  group('CreateSellerListing', () {
    const params = CreateListingParams(
      title: 'New',
      description: '',
      locality: 'L',
      city: 'C',
      state: 'S',
      price: 100,
      bedrooms: 2,
      bathrooms: 1,
      areaSqFt: 800,
      propertyType: 'Apartment',
    );

    test('returns listing detail from repository', () async {
      final result = await CreateSellerListing(repo)(params);
      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected right'), (d) => expect(d.id, '1'));
    });

    test('propagates Left on failure', () async {
      repo.failureToThrow = const NetworkFailure();
      expect((await CreateSellerListing(repo)(params)).isLeft(), isTrue);
    });
  });

  // ── GetSellerListingDetail ────────────────────────────────────────────────
  group('GetSellerListingDetail', () {
    test('returns detail for given id', () async {
      final result = await GetSellerListingDetail(repo)('1');
      result.fold((_) => fail('expected right'), (d) {
        expect(d.id, '1');
        expect(d.bedrooms, 3);
        expect(d.media, isNotEmpty);
      });
    });

    test('propagates Left on failure', () async {
      repo.failureToThrow = const NetworkFailure();
      expect((await GetSellerListingDetail(repo)('1')).isLeft(), isTrue);
    });
  });

  // ── UpdateSellerListing ───────────────────────────────────────────────────
  group('UpdateSellerListing', () {
    test('returns updated detail from repository', () async {
      const params = UpdateListingParams(listingId: '1', title: 'Updated');
      final result = await UpdateSellerListing(repo)(params);
      expect(result.isRight(), isTrue);
    });

    test('propagates Left on failure', () async {
      repo.failureToThrow = const NetworkFailure();
      const params = UpdateListingParams(listingId: '1');
      expect((await UpdateSellerListing(repo)(params)).isLeft(), isTrue);
    });
  });

  // ── DeleteSellerListing ───────────────────────────────────────────────────
  group('DeleteSellerListing', () {
    test('returns Right(null) from repository', () async {
      final result = await DeleteSellerListing(repo)('1');
      expect(result, const Right<Failure, void>(null));
    });

    test('propagates Left on failure', () async {
      repo.failureToThrow = const NetworkFailure();
      expect((await DeleteSellerListing(repo)('1')).isLeft(), isTrue);
    });
  });

  // ── UploadSellerListingMedia ──────────────────────────────────────────────
  group('UploadSellerListingMedia', () {
    const params =
        UploadListingMediaParams(listingId: '1', filePath: '/tmp/p.jpg');

    test('returns updated detail', () async {
      final result = await UploadSellerListingMedia(repo)(params);
      expect(result.isRight(), isTrue);
      result.fold(
          (_) => fail('expected right'), (d) => expect(d.media, isNotEmpty));
    });

    test('propagates Left on failure', () async {
      repo.failureToThrow = const NetworkFailure();
      expect((await UploadSellerListingMedia(repo)(params)).isLeft(), isTrue);
    });
  });

  // ── DeleteSellerListingMedia ──────────────────────────────────────────────
  group('DeleteSellerListingMedia', () {
    const params = DeleteListingMediaParams(listingId: '1', mediaId: 'm-1');

    test('returns Right(null) from repository', () async {
      final result = await DeleteSellerListingMedia(repo)(params);
      expect(result, const Right<Failure, void>(null));
    });

    test('propagates Left on failure', () async {
      repo.failureToThrow = const NetworkFailure();
      expect((await DeleteSellerListingMedia(repo)(params)).isLeft(), isTrue);
    });
  });

  // ── GetSellerLeads ────────────────────────────────────────────────────────
  group('GetSellerLeads', () {
    test('returns leads list', () async {
      final result = await GetSellerLeads(repo)(const NoParams());
      result.fold((_) => fail('expected right'), (l) {
        expect(l.first.id, 'lead-1');
        expect(l.first.offerAmount, 4800000.0);
      });
    });

    test('propagates Left on failure', () async {
      repo.failureToThrow = const NetworkFailure();
      expect((await GetSellerLeads(repo)(const NoParams())).isLeft(), isTrue);
    });
  });

  // ── SendCounterOffer ──────────────────────────────────────────────────────
  group('SendCounterOffer', () {
    const params = CounterOfferParams(
        leadId: 'lead-1', amount: 4900000, message: 'My offer');

    test('returns updated lead with counter amount', () async {
      final result = await SendCounterOffer(repo)(params);
      result.fold((_) => fail('expected right'), (lead) {
        expect(lead.counterOfferAmount, 4900000.0);
        expect(lead.status, 'counter_offered');
      });
    });

    test('propagates Left on failure', () async {
      repo.failureToThrow = const NetworkFailure();
      expect((await SendCounterOffer(repo)(params)).isLeft(), isTrue);
    });
  });

  // ── GetSellerAnalytics ────────────────────────────────────────────────────
  group('GetSellerAnalytics', () {
    test('returns analytics from repository', () async {
      final result = await GetSellerAnalytics(repo)(const NoParams());
      result.fold((_) => fail('expected right'), (a) {
        expect(a.totalListings, 10);
        expect(a.totalLeads, 15);
        expect(a.approvedCount, 7);
        expect(a.displayLeadConversionRate, closeTo(60.0, 0.1));
      });
    });

    test('propagates Left on failure', () async {
      repo.failureToThrow = const NetworkFailure();
      expect(
          (await GetSellerAnalytics(repo)(const NoParams())).isLeft(), isTrue);
    });
  });

  // ── GetSellerInquiries (legacy) ───────────────────────────────────────────
  group('GetSellerInquiries', () {
    test('returns inquiries list', () async {
      final result = await GetSellerInquiries(repo)(const NoParams());
      result.fold((_) => fail('expected right'),
          (i) => expect(i.first.buyerName, 'John Doe'));
    });

    test('propagates Left on failure', () async {
      repo.failureToThrow = const NetworkFailure();
      expect(
          (await GetSellerInquiries(repo)(const NoParams())).isLeft(), isTrue);
    });
  });

  // ── FeatureSellerListing (legacy) ─────────────────────────────────────────
  group('FeatureSellerListing', () {
    test('returns Right(null) from repository', () async {
      final result = await FeatureSellerListing(repo)('1');
      expect(result, const Right<Failure, void>(null));
    });

    test('propagates Left on failure', () async {
      repo.failureToThrow = const NetworkFailure();
      expect((await FeatureSellerListing(repo)('1')).isLeft(), isTrue);
    });
  });

  // ── CreateListingParams.toJson ────────────────────────────────────────────
  group('CreateListingParams.toJson', () {
    test('serialises all fields correctly', () {
      const p = CreateListingParams(
        title: 'T',
        description: 'D',
        locality: 'L',
        city: 'C',
        state: 'S',
        price: 500000,
        bedrooms: 3,
        bathrooms: 2,
        areaSqFt: 1200,
        propertyType: 'Villa',
      );
      final json = p.toJson();
      expect(json['title'], 'T');
      expect(json['price'], 500000.0);
      expect(json['bedrooms'], 3);
      expect(json['property_type'], 'Villa');
      expect(json['area_sq_ft'], 1200.0);
    });
  });

  // ── UpdateListingParams.toJson ────────────────────────────────────────────
  group('UpdateListingParams.toJson', () {
    test('only includes non-null fields', () {
      const p = UpdateListingParams(listingId: '1', title: 'Updated');
      final json = p.toJson();
      expect(json.containsKey('title'), isTrue);
      expect(json.containsKey('price'), isFalse);
      expect(json.containsKey('bedrooms'), isFalse);
    });

    test('includes all provided optional fields', () {
      const p = UpdateListingParams(
        listingId: '1',
        title: 'T',
        price: 200000,
        bedrooms: 2,
      );
      final json = p.toJson();
      expect(json['title'], 'T');
      expect(json['price'], 200000.0);
      expect(json['bedrooms'], 2);
    });
  });

  // ── CounterOfferParams.toJson ─────────────────────────────────────────────
  group('CounterOfferParams.toJson', () {
    test('includes amount and message when present', () {
      const p =
          CounterOfferParams(leadId: 'l-1', amount: 5000000, message: 'Final');
      final json = p.toJson();
      expect(json['counter_offer_amount'], 5000000.0);
      expect(json['message'], 'Final');
    });

    test('omits message key when null', () {
      const p = CounterOfferParams(leadId: 'l-1', amount: 5000000);
      expect(p.toJson().containsKey('message'), isFalse);
    });
  });
}
