/// Integration test: seller full lifecycle
///
/// Exercises the complete seller flow through domain layers
/// (repository → usecases → bloc) without any real network calls:
///
///   1. Load seller profile
///   2. Load listings + filter by status
///   3. Create a new listing
///   4. Fetch listing detail
///   5. Update listing fields
///   6. Upload media then delete it
///   7. Delete listing
///   8. Load sales leads
///   9. Send counter offer
///  10. Load analytics
///  11. Error paths across all blocs
library;

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/seller/domain/entities/create_listing_params.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_listing_status.dart';
import 'package:flutter_app/features/seller/domain/usecases/create_seller_listing.dart';
import 'package:flutter_app/features/seller/domain/usecases/delete_seller_listing.dart';
import 'package:flutter_app/features/seller/domain/usecases/delete_seller_listing_media.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_analytics.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_inquiries.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_leads.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_listing_detail.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_listings.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_profile.dart';
import 'package:flutter_app/features/seller/domain/usecases/send_counter_offer.dart';
import 'package:flutter_app/features/seller/domain/usecases/update_seller_listing.dart';
import 'package:flutter_app/features/seller/domain/usecases/upload_seller_listing_media.dart';
import 'package:flutter_app/features/seller/domain/usecases/feature_seller_listing.dart';
import 'package:flutter_app/features/seller/presentation/bloc/seller_dashboard_bloc.dart';
import 'package:flutter_app/features/seller/presentation/bloc/seller_leads_bloc.dart';
import 'package:flutter_app/features/seller/presentation/bloc/seller_listings_bloc.dart';
import 'package:flutter_app/features/seller/presentation/bloc/seller_profile_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_fixtures.dart';

// ─── Bloc builder helpers ─────────────────────────────────────────────────────

SellerProfileBloc _profileBloc(FakeSellerDashboardRepository repo) =>
    SellerProfileBloc(getSellerProfile: GetSellerProfile(repo));

SellerListingsBloc _listingsBloc(FakeSellerDashboardRepository repo) =>
    SellerListingsBloc(
      getSellerListings: GetSellerListings(repo),
      createSellerListing: CreateSellerListing(repo),
      getSellerListingDetail: GetSellerListingDetail(repo),
      updateSellerListing: UpdateSellerListing(repo),
      deleteSellerListing: DeleteSellerListing(repo),
      uploadSellerListingMedia: UploadSellerListingMedia(repo),
      deleteSellerListingMedia: DeleteSellerListingMedia(repo),
    );

SellerLeadsBloc _leadsBloc(FakeSellerDashboardRepository repo) =>
    SellerLeadsBloc(
      getSellerLeads: GetSellerLeads(repo),
      sendCounterOffer: SendCounterOffer(repo),
    );

SellerDashboardBloc _dashboardBloc(FakeSellerDashboardRepository repo) =>
    SellerDashboardBloc(
      getSellerListings: GetSellerListings(repo),
      getSellerInquiries: GetSellerInquiries(repo),
      getSellerAnalytics: GetSellerAnalytics(repo),
      featureSellerListing: FeatureSellerListing(repo),
    );

// ─── Integration tests ────────────────────────────────────────────────────────

void main() {
  // ── 1. Seller profile load ────────────────────────────────────────────────

  group('Step 1 — Seller profile loads correctly', () {
    blocTest<SellerProfileBloc, SellerProfileState>(
      'SellerProfileStarted emits loading → loaded with correct profile',
      build: () => _profileBloc(FakeSellerDashboardRepository()),
      act: (b) => b.add(const SellerProfileStarted()),
      expect: () => [
        predicate<SellerProfileState>(
            (s) => s.status == SellerProfileStatus.loading),
        predicate<SellerProfileState>((s) =>
            s.status == SellerProfileStatus.loaded &&
            s.profile != null &&
            s.profile!.id == 'seller-1' &&
            s.profile!.name == 'Priya Sharma' &&
            s.profile!.isVerified),
      ],
    );

    blocTest<SellerProfileBloc, SellerProfileState>(
      'Refresh keeps profile and transitions to loaded',
      build: () => _profileBloc(FakeSellerDashboardRepository()),
      act: (b) async {
        b.add(const SellerProfileStarted());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(const SellerProfileRefreshed());
      },
      verify: (b) {
        expect(b.state.status, SellerProfileStatus.loaded);
        expect(b.state.profile, isNotNull);
      },
    );
  });

  // ── 2. Listings load + filter ─────────────────────────────────────────────

  group('Step 2 — Listings load and status filter works', () {
    blocTest<SellerListingsBloc, SellerListingsState>(
      'SellerListingsStarted emits loading → loaded with listings',
      build: () => _listingsBloc(FakeSellerDashboardRepository()),
      act: (b) => b.add(const SellerListingsStarted()),
      expect: () => [
        predicate<SellerListingsState>(
            (s) => s.status == SellerListingsStatus.loading),
        predicate<SellerListingsState>((s) =>
            s.status == SellerListingsStatus.success &&
            s.listings.isNotEmpty &&
            s.listings.first.id == '1'),
      ],
    );

    blocTest<SellerListingsBloc, SellerListingsState>(
      'Filtering by approved returns matching listings',
      build: () => _listingsBloc(FakeSellerDashboardRepository()),
      act: (b) async {
        b.add(const SellerListingsStarted());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(const SellerListingsStatusFilterChanged(
            SellerListingStatus.approved));
      },
      verify: (b) {
        expect(b.state.selectedStatus, SellerListingStatus.approved);
        // fixture listing is approved — should appear
        expect(b.state.filteredListings, isNotEmpty);
      },
    );

    blocTest<SellerListingsBloc, SellerListingsState>(
      'Filtering by draft returns empty (fixture is approved)',
      build: () => _listingsBloc(FakeSellerDashboardRepository()),
      act: (b) async {
        b.add(const SellerListingsStarted());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(
            const SellerListingsStatusFilterChanged(SellerListingStatus.draft));
      },
      verify: (b) => expect(b.state.filteredListings, isEmpty),
    );

    blocTest<SellerListingsBloc, SellerListingsState>(
      'Clearing filter (null) returns all listings',
      build: () => _listingsBloc(FakeSellerDashboardRepository()),
      act: (b) async {
        b.add(const SellerListingsStarted());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(
            const SellerListingsStatusFilterChanged(SellerListingStatus.draft));
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(const SellerListingsStatusFilterChanged(null));
      },
      verify: (b) {
        expect(b.state.selectedStatus, isNull);
        expect(
            b.state.filteredListings.length, equals(b.state.listings.length));
      },
    );
  });

  // ── 3. Create listing ─────────────────────────────────────────────────────

  group('Step 3 — Create a new listing', () {
    const createParams = CreateListingParams(
      purpose: SellerListingPurpose.sale,
      type: SellerPropertyType.apartment,
      area: 1100,
      description: 'Spacious 2BHK in Kondapur',
      address: 'Kondapur, Hyderabad',
      city: 'Hyderabad',
      locality: 'Kondapur',
      lat: 17.4,
      lng: 78.5,
      bhk: 2,
      price: 3500000,
    );

    blocTest<SellerListingsBloc, SellerListingsState>(
      'SellerListingCreateRequested emits saving → success',
      build: () => _listingsBloc(FakeSellerDashboardRepository()),
      act: (b) => b.add(const SellerListingCreateRequested(createParams)),
      expect: () => [
        predicate<SellerListingsState>(
            (s) => s.mutationStatus == SellerListingMutationStatus.saving),
        predicate<SellerListingsState>((s) =>
            s.mutationStatus == SellerListingMutationStatus.success &&
            s.selectedDetail != null &&
            s.message != null),
        anything, // refresh loaded state
      ],
    );

    test('CreateSellerListing usecase serialises params correctly', () async {
      final repo = FakeSellerDashboardRepository();
      final result = await CreateSellerListing(repo)(createParams);
      expect(result.isRight(), isTrue);
      final json = createParams.toJson();
      expect(json['purpose'], 'SALE');
      expect(json['bhk'], 2);
      expect(json['type'], 'APARTMENT');
    });
  });

  // ── 4. Fetch listing detail ───────────────────────────────────────────────

  group('Step 4 — Fetch listing detail', () {
    blocTest<SellerListingsBloc, SellerListingsState>(
      'SellerListingDetailRequested populates selectedDetail',
      build: () => _listingsBloc(FakeSellerDashboardRepository()),
      act: (b) => b.add(const SellerListingDetailRequested('1')),
      expect: () => [
        predicate<SellerListingsState>(
            (s) => s.detailStatus == SellerListingDetailStatus.loading),
        predicate<SellerListingsState>((s) =>
            s.detailStatus == SellerListingDetailStatus.success &&
            s.selectedDetail != null &&
            s.selectedDetail!.id == '1' &&
            s.selectedDetail!.media.isNotEmpty),
      ],
    );

    test('GetSellerListingDetail usecase returns full detail entity', () async {
      final repo = FakeSellerDashboardRepository();
      final result = await GetSellerListingDetail(repo)('1');
      result.fold((_) => fail('expected right'), (d) {
        expect(d.id, '1');
        expect(d.bathrooms, 2);
        expect(d.areaSqFt, 1450.0);
        expect(d.coverImageUrl, isNotEmpty);
      });
    });
  });

  // ── 5. Update listing ─────────────────────────────────────────────────────

  group('Step 5 — Update listing fields', () {
    blocTest<SellerListingsBloc, SellerListingsState>(
      'SellerListingUpdateRequested emits saving → success with message',
      build: () => _listingsBloc(FakeSellerDashboardRepository()),
      act: (b) => b.add(const SellerListingUpdateRequested(
          UpdateListingParams(listingId: '1', price: 3500000))),
      expect: () => [
        predicate<SellerListingsState>(
            (s) => s.mutationStatus == SellerListingMutationStatus.saving),
        predicate<SellerListingsState>((s) =>
            s.mutationStatus == SellerListingMutationStatus.success &&
            s.message != null),
        anything,
      ],
    );

    test('UpdateListingParams only serialises non-null fields', () {
      const p = UpdateListingParams(listingId: '1', price: 4000000);
      final json = p.toJson();
      expect(json.containsKey('price'), isTrue);
      expect(json.containsKey('title'), isFalse);
      expect(json.containsKey('bedrooms'), isFalse);
    });
  });

  // ── 6. Upload media then delete it ────────────────────────────────────────

  group('Step 6 — Media upload then delete', () {
    blocTest<SellerListingsBloc, SellerListingsState>(
      'MediaUploadRequested emits saving → success',
      build: () => _listingsBloc(FakeSellerDashboardRepository()),
      act: (b) => b.add(const SellerListingMediaUploadRequested(
          UploadListingMediaParams(listingId: '1', filePath: '/tmp/img.jpg'))),
      expect: () => [
        predicate<SellerListingsState>(
            (s) => s.mutationStatus == SellerListingMutationStatus.saving),
        predicate<SellerListingsState>(
            (s) => s.mutationStatus == SellerListingMutationStatus.success),
      ],
    );

    blocTest<SellerListingsBloc, SellerListingsState>(
      'MediaDeleteRequested emits saving → success',
      build: () => _listingsBloc(FakeSellerDashboardRepository()),
      act: (b) => b.add(const SellerListingMediaDeleteRequested(
          DeleteListingMediaParams(listingId: '1', mediaId: 'm-1'))),
      expect: () => [
        predicate<SellerListingsState>(
            (s) => s.mutationStatus == SellerListingMutationStatus.saving),
        predicate<SellerListingsState>(
            (s) => s.mutationStatus == SellerListingMutationStatus.success),
      ],
    );

    test('UploadSellerListingMedia usecase returns updated detail', () async {
      final repo = FakeSellerDashboardRepository();
      const params =
          UploadListingMediaParams(listingId: '1', filePath: '/tmp/a.jpg');
      final result = await UploadSellerListingMedia(repo)(params);
      expect(result.isRight(), isTrue);
      result.fold(
          (_) => fail('expected right'), (d) => expect(d.media, isNotEmpty));
    });

    test('DeleteSellerListingMedia usecase returns Right(null)', () async {
      final repo = FakeSellerDashboardRepository();
      const params = DeleteListingMediaParams(listingId: '1', mediaId: 'm-1');
      final result = await DeleteSellerListingMedia(repo)(params);
      expect(result, const Right<Failure, void>(null));
    });
  });

  // ── 7. Delete listing ─────────────────────────────────────────────────────

  group('Step 7 — Delete listing', () {
    blocTest<SellerListingsBloc, SellerListingsState>(
      'SellerListingDeleteRequested removes listing from state',
      build: () => _listingsBloc(FakeSellerDashboardRepository()),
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
        expect(b.state.deletingListingIds.contains('1'), isFalse);
        expect(b.state.message, isNotNull);
      },
    );

    test('DeleteSellerListing usecase returns Right(null)', () async {
      final repo = FakeSellerDashboardRepository();
      final result = await DeleteSellerListing(repo)('1');
      expect(result, const Right<Failure, void>(null));
    });
  });

  // ── 8. Load sales leads ───────────────────────────────────────────────────

  group('Step 8 — Load sales leads', () {
    blocTest<SellerLeadsBloc, SellerLeadsState>(
      'SellerLeadsStarted emits loading → loaded with leads',
      build: () => _leadsBloc(FakeSellerDashboardRepository()),
      act: (b) => b.add(const SellerLeadsStarted()),
      expect: () => [
        predicate<SellerLeadsState>(
            (s) => s.status == SellerLeadsStatus.loading),
        predicate<SellerLeadsState>((s) =>
            s.status == SellerLeadsStatus.loaded &&
            s.leads.isNotEmpty &&
            s.leads.first.id == 'lead-1' &&
            s.leads.first.offerAmount == 4800000.0),
      ],
    );

    test('GetSellerLeads usecase returns correct lead data', () async {
      final repo = FakeSellerDashboardRepository();
      final result = await GetSellerLeads(repo)(const NoParams());
      result.fold((_) => fail('expected right'), (leads) {
        expect(leads.first.buyerName, 'Ravi Kumar');
        expect(leads.first.status, 'open');
        expect(leads.first.counterOfferAmount, isNull);
      });
    });
  });

  // ── 9. Send counter offer ─────────────────────────────────────────────────

  group('Step 9 — Send counter offer', () {
    blocTest<SellerLeadsBloc, SellerLeadsState>(
      'CounterOfferRequested updates lead status in state',
      build: () => _leadsBloc(FakeSellerDashboardRepository()),
      seed: () => SellerLeadsState(
        status: SellerLeadsStatus.loaded,
        leads: [getSampleSellerLead()],
        submittingLeadIds: const {},
        message: null,
      ),
      act: (b) => b.add(const SellerLeadsCounterOfferRequested(
          CounterOfferParams(leadId: 'lead-1', amount: 4900000))),
      verify: (b) {
        final lead = b.state.leads.firstWhere((l) => l.id == 'lead-1');
        expect(lead.counterOfferAmount, 4900000.0);
        expect(lead.status, 'counter_offered');
        expect(b.state.message, isNotNull);
        expect(b.state.submittingLeadIds.contains('lead-1'), isFalse);
      },
    );

    test('CounterOfferParams.toJson serialises correctly', () {
      const p = CounterOfferParams(
          leadId: 'lead-1', amount: 5000000, message: 'Best price');
      final json = p.toJson();
      expect(json['counter_offer_amount'], 5000000.0);
      expect(json['message'], 'Best price');
    });

    test('CounterOfferParams.toJson omits message when null', () {
      const p = CounterOfferParams(leadId: 'lead-1', amount: 5000000);
      expect(p.toJson().containsKey('message'), isFalse);
    });
  });

  // ── 10. Load analytics ────────────────────────────────────────────────────

  group('Step 10 — Load sales analytics', () {
    blocTest<SellerDashboardBloc, SellerDashboardState>(
      'SellerDashboardStarted loads listings + inquiries + analytics',
      build: () => _dashboardBloc(FakeSellerDashboardRepository()),
      act: (b) => b.add(const SellerDashboardStarted()),
      expect: () => [
        predicate<SellerDashboardState>(
            (s) => s.status == SellerDashboardStatus.loading),
        predicate<SellerDashboardState>((s) =>
            s.status == SellerDashboardStatus.loaded &&
            s.listings.isNotEmpty &&
            s.analytics != null &&
            s.analytics!.totalListings == 10 &&
            s.analytics!.totalLeads == 15 &&
            s.analytics!.approvedCount == 7),
      ],
    );

    test('GetSellerAnalytics returns computed display conversion rate',
        () async {
      final repo = FakeSellerDashboardRepository();
      final result = await GetSellerAnalytics(repo)(const NoParams());
      result.fold((_) => fail('expected right'), (a) {
        expect(a.displayLeadConversionRate, closeTo(60.0, 0.1));
        expect(a.soldCount, 0);
        expect(a.draftCount, 2);
      });
    });
  });

  // ── 11. Error paths ───────────────────────────────────────────────────────

  group('Step 11 — Error paths across all blocs', () {
    blocTest<SellerProfileBloc, SellerProfileState>(
      'Profile bloc emits failure when repo fails',
      build: () => _profileBloc(FakeSellerDashboardRepository()
        ..failureToThrow = const NetworkFailure()),
      act: (b) => b.add(const SellerProfileStarted()),
      expect: () => [
        predicate<SellerProfileState>(
            (s) => s.status == SellerProfileStatus.loading),
        predicate<SellerProfileState>((s) =>
            s.status == SellerProfileStatus.failure && s.message != null),
      ],
    );

    blocTest<SellerListingsBloc, SellerListingsState>(
      'Listings bloc emits failure when repo fails',
      build: () => _listingsBloc(FakeSellerDashboardRepository()
        ..failureToThrow = const NetworkFailure()),
      act: (b) => b.add(const SellerListingsStarted()),
      expect: () => [
        predicate<SellerListingsState>(
            (s) => s.status == SellerListingsStatus.loading),
        predicate<SellerListingsState>((s) =>
            s.status == SellerListingsStatus.failure && s.message != null),
      ],
    );

    blocTest<SellerListingsBloc, SellerListingsState>(
      'Create bloc emits idle+error when repo fails',
      build: () => _listingsBloc(FakeSellerDashboardRepository()
        ..failureToThrow = const NetworkFailure()),
      act: (b) => b.add(const SellerListingCreateRequested(CreateListingParams(
        purpose: SellerListingPurpose.sale,
        type: SellerPropertyType.apartment,
        area: 500,
        description: '',
        address: 'Test',
        city: 'C',
        locality: 'L',
        lat: 17.0,
        lng: 78.0,
      ))),
      verify: (b) {
        expect(b.state.mutationStatus, SellerListingMutationStatus.idle);
        expect(b.state.message, isNotNull);
      },
    );

    blocTest<SellerListingsBloc, SellerListingsState>(
      'Delete emits error message when repo fails',
      build: () => _listingsBloc(FakeSellerDashboardRepository()
        ..failureToThrow = const NetworkFailure()),
      act: (b) => b.add(const SellerListingDeleteRequested('1')),
      verify: (b) => expect(b.state.message, isNotNull),
    );

    blocTest<SellerLeadsBloc, SellerLeadsState>(
      'Leads bloc emits failure when repo fails',
      build: () => _leadsBloc(FakeSellerDashboardRepository()
        ..failureToThrow = const NetworkFailure()),
      act: (b) => b.add(const SellerLeadsStarted()),
      expect: () => [
        predicate<SellerLeadsState>(
            (s) => s.status == SellerLeadsStatus.loading),
        predicate<SellerLeadsState>(
            (s) => s.status == SellerLeadsStatus.failure && s.message != null),
      ],
    );

    blocTest<SellerLeadsBloc, SellerLeadsState>(
      'Counter offer bloc emits error message when repo fails',
      build: () => _leadsBloc(FakeSellerDashboardRepository()
        ..failureToThrow = const NetworkFailure()),
      seed: () => SellerLeadsState(
        status: SellerLeadsStatus.loaded,
        leads: [getSampleSellerLead()],
        submittingLeadIds: const {},
        message: null,
      ),
      act: (b) => b.add(const SellerLeadsCounterOfferRequested(
          CounterOfferParams(leadId: 'lead-1', amount: 100))),
      verify: (b) {
        expect(b.state.submittingLeadIds.contains('lead-1'), isFalse);
        expect(b.state.message, isNotNull);
      },
    );

    blocTest<SellerDashboardBloc, SellerDashboardState>(
      'Dashboard bloc emits failure when analytics repo fails',
      build: () => _dashboardBloc(FakeSellerDashboardRepository()
        ..failureToThrow = const NetworkFailure()),
      act: (b) => b.add(const SellerDashboardStarted()),
      expect: () => [
        predicate<SellerDashboardState>(
            (s) => s.status == SellerDashboardStatus.loading),
        predicate<SellerDashboardState>(
            (s) => s.status == SellerDashboardStatus.failure),
      ],
    );
  });

  // ── Cross-cutting: message clearing ──────────────────────────────────────

  group('Cross-cutting — message clearing', () {
    blocTest<SellerListingsBloc, SellerListingsState>(
      'SellerListingsMessageCleared nulls message',
      build: () => _listingsBloc(FakeSellerDashboardRepository()),
      seed: () => const SellerListingsState(
        status: SellerListingsStatus.success,
        detailStatus: SellerListingDetailStatus.initial,
        mutationStatus: SellerListingMutationStatus.idle,
        listings: [],
        selectedDetail: null,
        selectedStatus: null,
        deletingListingIds: {},
        message: 'Old message',
      ),
      act: (b) => b.add(const SellerListingsMessageCleared()),
      verify: (b) => expect(b.state.message, isNull),
    );

    blocTest<SellerLeadsBloc, SellerLeadsState>(
      'SellerLeadsMessageCleared nulls message',
      build: () => _leadsBloc(FakeSellerDashboardRepository()),
      seed: () => const SellerLeadsState(
        status: SellerLeadsStatus.loaded,
        leads: [],
        submittingLeadIds: {},
        message: 'Some toast',
      ),
      act: (b) => b.add(const SellerLeadsMessageCleared()),
      verify: (b) => expect(b.state.message, isNull),
    );
  });

  // ── Cross-cutting: refresh ────────────────────────────────────────────────

  group('Cross-cutting — refresh flows', () {
    blocTest<SellerListingsBloc, SellerListingsState>(
      'SellerListingsRefreshed re-loads listings without loading state',
      build: () => _listingsBloc(FakeSellerDashboardRepository()),
      act: (b) => b.add(const SellerListingsRefreshed()),
      expect: () => [
        predicate<SellerListingsState>(
            (s) => s.status == SellerListingsStatus.success),
      ],
    );

    blocTest<SellerLeadsBloc, SellerLeadsState>(
      'SellerLeadsRefreshed re-loads without going through loading',
      build: () => _leadsBloc(FakeSellerDashboardRepository()),
      act: (b) => b.add(const SellerLeadsRefreshed()),
      expect: () => [
        predicate<SellerLeadsState>(
            (s) => s.status == SellerLeadsStatus.loaded && s.leads.isNotEmpty),
      ],
    );

    blocTest<SellerDashboardBloc, SellerDashboardState>(
      'SellerDashboardRefreshed emits loaded with message',
      build: () => _dashboardBloc(FakeSellerDashboardRepository()),
      act: (b) => b.add(const SellerDashboardRefreshed()),
      expect: () => [
        predicate<SellerDashboardState>((s) =>
            s.status == SellerDashboardStatus.loaded &&
            s.message == 'Seller dashboard refreshed'),
      ],
    );
  });
}
