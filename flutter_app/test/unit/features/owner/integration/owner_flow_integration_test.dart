/// Integration test: owner full lifecycle
///
/// Exercises the complete owner flow through domain layers (repository →
/// usecases → bloc) without any real network calls:
///
///   1. Load dashboard (profile + listings + interests + analytics)
///   2. Create a new listing
///   3. Upload media, then delete one media item
///   4. Fetch single listing detail
///   5. Edit listing fields (manage)
///   6. Change listing status → rented
///   7. Boost listing
///   8. View seeker interactions (interests + site visits)
///   9. Respond to a site visit
///  10. Delete listing
library;

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/core/error/failures.dart';
// Owner dashboard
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
import 'package:flutter_app/features/owner/domain/usecases/upload_owner_listing_media.dart';
import 'package:flutter_app/features/owner/domain/usecases/delete_owner_listing_media.dart';
import 'package:flutter_app/features/owner/presentation/bloc/owner_dashboard_bloc.dart';

// Add listing
import 'package:flutter_app/features/owner/add_listing/domain/entities/add_listing_draft_entity.dart';
import 'package:flutter_app/features/owner/add_listing/domain/entities/created_listing_entity.dart';
import 'package:flutter_app/features/owner/add_listing/domain/repositories/add_listing_repository.dart';
import 'package:flutter_app/features/owner/add_listing/domain/usecases/create_listing.dart';
import 'package:flutter_app/features/owner/add_listing/domain/usecases/delete_listing_media.dart';
import 'package:flutter_app/features/owner/add_listing/domain/usecases/generate_ai_content.dart';
import 'package:flutter_app/features/owner/add_listing/domain/usecases/upload_listing_media.dart';
import 'package:flutter_app/features/owner/add_listing/presentation/bloc/add_listing_bloc.dart';

// Manage listing
import 'package:flutter_app/features/owner/presentation/bloc/manage_listing_bloc.dart';

// Seeker interactions
import 'package:flutter_app/features/owner/seeker_interactions/domain/entities/owner_site_visit_entity.dart';
import 'package:flutter_app/features/owner/seeker_interactions/domain/repositories/seeker_interactions_repository.dart';
import 'package:flutter_app/features/owner/seeker_interactions/domain/usecases/get_owner_seeker_interests.dart';
import 'package:flutter_app/features/owner/seeker_interactions/domain/usecases/get_owner_site_visits.dart';
import 'package:flutter_app/features/owner/seeker_interactions/domain/usecases/respond_to_site_visit.dart';
import 'package:flutter_app/features/owner/seeker_interactions/presentation/bloc/seeker_interactions_bloc.dart';

// ─── Shared fixtures ─────────────────────────────────────────────────────────

final _kProfile = OwnerProfile(
  id: 'owner-1',
  name: 'Alice Owner',
  email: 'alice@owner.com',
  phone: '9999999999',
  role: 'OWNER',
  isVerified: true,
  isActive: true,
  avatar: '',
  createdAt: DateTime(2023),
  updatedAt: DateTime(2024),
  listingCount: 1,
);

const _kListing = OwnerListingEntity(
  id: 'l-1',
  title: '2BHK Apartment',
  locality: 'Banjara Hills',
  city: 'Hyderabad',
  price: 22000,
  imageUrl: '',
  bedrooms: 2,
  areaSqft: 1100,
  interestedBuyersCount: 3,
  status: OwnerListingStatus.approved,
);

const _kRentedListing = OwnerListingEntity(
  id: 'l-1',
  title: '2BHK Apartment',
  locality: 'Banjara Hills',
  city: 'Hyderabad',
  price: 22000,
  imageUrl: '',
  bedrooms: 2,
  areaSqft: 1100,
  interestedBuyersCount: 3,
  status: OwnerListingStatus.rented,
);

const _kBoostedListing = OwnerListingEntity(
  id: 'l-1',
  title: '2BHK Apartment',
  locality: 'Banjara Hills',
  city: 'Hyderabad',
  price: 22000,
  imageUrl: '',
  bedrooms: 2,
  areaSqft: 1100,
  interestedBuyersCount: 3,
  status: OwnerListingStatus.approved,
);

const _kInterest = OwnerBuyerInterestEntity(
  id: 'i-1',
  buyerName: 'Bob Buyer',
  listingId: 'l-1',
  listingTitle: '2BHK Apartment',
  phone: '8888888888',
  email: 'bob@buyer.com',
  budget: '25k',
  note: 'Interested',
);

const _kAnalytics = OwnerAnalyticsEntity(
  totalListings: 1,
  totalInterestedBuyers: 3,
  totalViews: 120,
  totalLeads: 3,
  leadConversionRate: 0.6,
  boostedListings: 0,
  averageResponseMinutes: 30,
  statusBreakdown: {OwnerListingStatus.approved: 1},
);

const _kCreated = CreatedListingEntity(
  id: 'l-new',
  title: 'New Listing',
  moderationStatus: ModerationStatus.pending,
);

OwnerSiteVisitEntity _visit(
        {SiteVisitStatus status = SiteVisitStatus.pending}) =>
    OwnerSiteVisitEntity(
      id: 'v-1',
      seekerName: 'Carol',
      seekerPhone: '7777777777',
      seekerEmail: 'carol@test.com',
      listingId: 'l-1',
      listingTitle: '2BHK Apartment',
      visitTime: '11:00 AM',
      message: 'Can I visit?',
      status: status,
    );

// ─── Fake repositories ────────────────────────────────────────────────────────

class _FakeDashboardRepo implements OwnerDashboardRepository {
  OwnerListingEntity currentListing;
  bool boostCalled = false;
  bool deleteListingCalled = false;

  _FakeDashboardRepo({OwnerListingEntity? listing})
      : currentListing = listing ?? _kListing;

  @override
  Future<Either<Failure, OwnerProfile>> getProfile() async => Right(_kProfile);

  @override
  Future<Either<Failure, OwnerProfile>> updateProfile(
          Map<String, dynamic> fields) async =>
      Right(_kProfile.copyWith(
          name: fields['name'] as String? ?? _kProfile.name));

  @override
  Future<Either<Failure, void>> deleteProfile() async => const Right(null);

  @override
  Future<Either<Failure, List<OwnerListingEntity>>> getListings() async =>
      Right([currentListing]);

  @override
  Future<Either<Failure, OwnerListingEntity>> getListing(
          String listingId) async =>
      Right(currentListing);

  @override
  Future<Either<Failure, List<OwnerBuyerInterestEntity>>>
      getInterests() async => const Right([_kInterest]);

  @override
  Future<Either<Failure, OwnerAnalyticsEntity>> getAnalytics() async =>
      const Right(_kAnalytics);

  @override
  Future<Either<Failure, void>> boostListing(String listingId) async {
    boostCalled = true;
    currentListing = _kBoostedListing;
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> deleteListing(String listingId) async {
    deleteListingCalled = true;
    return const Right(null);
  }

  @override
  Future<Either<Failure, OwnerListingEntity>> updateListing(
      String listingId, Map<String, dynamic> fields) async {
    final updated = OwnerListingEntity(
      id: currentListing.id,
      title: fields['title'] as String? ?? currentListing.title,
      locality: fields['locality'] as String? ?? currentListing.locality,
      city: fields['city'] as String? ?? currentListing.city,
      price: (fields['price'] as num?)?.toDouble() ?? currentListing.price,
      imageUrl: currentListing.imageUrl,
      bedrooms: fields['bedrooms'] as int? ?? currentListing.bedrooms,
      areaSqft:
          (fields['area_sqft'] as num?)?.toDouble() ?? currentListing.areaSqft,
      interestedBuyersCount: currentListing.interestedBuyersCount,
      status: currentListing.status,
    );
    currentListing = updated;
    return Right(updated);
  }

  @override
  Future<Either<Failure, OwnerListingEntity>> updateListingStatus(
      String listingId, OwnerListingStatus status) async {
    final updated = OwnerListingEntity(
      id: currentListing.id,
      title: currentListing.title,
      locality: currentListing.locality,
      city: currentListing.city,
      price: currentListing.price,
      imageUrl: currentListing.imageUrl,
      bedrooms: currentListing.bedrooms,
      areaSqft: currentListing.areaSqft,
      interestedBuyersCount: currentListing.interestedBuyersCount,
      status: status,
    );
    currentListing = updated;
    return Right(updated);
  }

  @override
  Future<Either<Failure, OwnerListingEntity>> uploadListingMedia(
      String listingId, String filePath) async =>
      Right(currentListing);

  @override
  Future<Either<Failure, void>> deleteListingMedia(
      String listingId, String mediaId) async => const Right(null);
}

class _FakeAddListingRepo implements AddListingRepository {
  bool mediaDeleted = false;
  String? lastDeletedMediaId;

  @override
  Future<Either<Failure, CreatedListingEntity>> createListing(
          AddListingDraftEntity draft) async =>
      const Right(_kCreated);

  @override
  Future<Either<Failure, List<String>>> uploadMedia({
    required String listingId,
    required List<String> filePaths,
    required bool isVideo,
  }) async =>
      const Right(['https://cdn.test/photo.jpg']);

  @override
  Future<Either<Failure, void>> deleteMedia({
    required String listingId,
    required String mediaId,
  }) async {
    mediaDeleted = true;
    lastDeletedMediaId = mediaId;
    return const Right(null);
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> generateAiContent(
          AddListingDraftEntity draft) async =>
      const Right({
        'description': 'Spacious flat',
        'amenities': ['Parking']
      });
}

class _FakeSeekerRepo implements SeekerInteractionsRepository {
  SiteVisitStatus lastRespondStatus = SiteVisitStatus.pending;

  @override
  Future<Either<Failure, List<OwnerBuyerInterestEntity>>>
      getInterests() async => const Right([_kInterest]);

  @override
  Future<Either<Failure, List<OwnerSiteVisitEntity>>> getSiteVisits() async =>
      Right([_visit(status: SiteVisitStatus.pending)]);

  @override
  Future<Either<Failure, OwnerSiteVisitEntity>> respondToSiteVisit(
      String visitId, SiteVisitStatus response) async {
    lastRespondStatus = response;
    return Right(_visit(status: response));
  }
}

// ─── Builder helpers ──────────────────────────────────────────────────────────

OwnerDashboardBloc _dashboardBloc(OwnerDashboardRepository repo) {
  return OwnerDashboardBloc(
    getOwnerProfile: GetOwnerProfile(repo),
    updateOwnerProfile: UpdateOwnerProfile(repo),
    deleteOwnerProfile: DeleteOwnerProfile(repo),
    getOwnerListings: GetOwnerListings(repo),
    getOwnerInterests: GetOwnerInterests(repo),
    getOwnerAnalytics: GetOwnerAnalytics(repo),
  );
}

AddListingBloc _addListingBloc(AddListingRepository repo) {
  return AddListingBloc(
    createListing: CreateListing(repo),
    uploadListingMedia: UploadListingMedia(repo),
    generateAiContent: GenerateAiContent(repo),
  );
}

ManageListingBloc _manageBloc(OwnerDashboardRepository repo) {
  return ManageListingBloc(
    listing: _kListing,
    updateOwnerListing: UpdateOwnerListing(repo),
    updateOwnerListingStatus: UpdateOwnerListingStatus(repo),
    deleteOwnerListing: DeleteOwnerListing(repo),
    uploadOwnerListingMedia: UploadOwnerListingMedia(repo),
    deleteOwnerListingMedia: DeleteOwnerListingMedia(repo),
  );
}

SeekerInteractionsBloc _seekerBloc(SeekerInteractionsRepository repo) {
  return SeekerInteractionsBloc(
    getOwnerSeekerInterests: GetOwnerSeekerInterests(repo),
    getOwnerSiteVisits: GetOwnerSiteVisits(repo),
    respondToSiteVisit: RespondToSiteVisit(repo),
  );
}

// ─── Integration tests ────────────────────────────────────────────────────────

void main() {
  // ── 1. Dashboard load ───────────────────────────────────────────────────────

  group('Step 1 — Dashboard loads profile, listings, interests, analytics', () {
    blocTest<OwnerDashboardBloc, OwnerDashboardState>(
      'OwnerDashboardStarted emits loading → loaded with all data',
      build: () => _dashboardBloc(_FakeDashboardRepo()),
      act: (b) => b.add(const OwnerDashboardStarted()),
      expect: () => [
        predicate<OwnerDashboardState>(
            (s) => s.status == OwnerDashboardStatus.loading),
        predicate<OwnerDashboardState>((s) =>
            s.status == OwnerDashboardStatus.loaded &&
            s.profile != null &&
            s.profile!.id == 'owner-1' &&
            s.listings.isNotEmpty &&
            s.listings.first.id == 'l-1' &&
            s.interests.isNotEmpty &&
            s.analytics != null &&
            s.analytics!.totalListings == 1),
      ],
    );

    test('filteredListings returns all listings when no filter set', () async {
      final bloc = _dashboardBloc(_FakeDashboardRepo());
      bloc.add(const OwnerDashboardStarted());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.filteredListings.length,
          equals(bloc.state.listings.length));
      await bloc.close();
    });

    blocTest<OwnerDashboardBloc, OwnerDashboardState>(
      'OwnerDashboardStatusFilterChanged filters listings by status',
      build: () => _dashboardBloc(_FakeDashboardRepo()),
      act: (b) async {
        b.add(const OwnerDashboardStarted());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(const OwnerDashboardStatusFilterChanged(
            OwnerListingStatus.pending));
      },
      verify: (b) {
        expect(b.state.selectedStatus, OwnerListingStatus.pending);
        // all listings are approved — filtered list should be empty
        expect(b.state.filteredListings, isEmpty);
      },
    );
  });

  // ── 2. Create listing ───────────────────────────────────────────────────────

  group('Step 2 — Create a new listing', () {
    blocTest<AddListingBloc, AddListingState>(
      'AddListingSubmitted emits loading → success with created listing',
      build: () => _addListingBloc(_FakeAddListingRepo()),
      act: (b) => b.add(const AddListingSubmitted()),
      expect: () => [
        predicate<AddListingState>((s) => s.status == AddListingStatus.loading),
        predicate<AddListingState>((s) =>
            s.status == AddListingStatus.success &&
            s.createdListing != null &&
            s.createdListing!.id == 'l-new' &&
            s.createdListing!.moderationStatus == ModerationStatus.pending),
      ],
    );

    blocTest<AddListingBloc, AddListingState>(
      'Draft is built correctly across multiple field updates',
      build: () => _addListingBloc(_FakeAddListingRepo()),
      act: (b) {
        b.add(const AddListingBasicUpdated(title: 'My Flat'));
        b.add(const AddListingPriceUpdated(rent: 18000, deposit: 54000));
        b.add(
            const AddListingAmenityToggled(amenityKey: 'parking', value: true));
        b.add(const AddListingPhotosAdded(['/photo1.jpg', '/photo2.jpg']));
      },
      verify: (b) {
        expect(b.state.draft.title, 'My Flat');
        expect(b.state.draft.rent, 18000);
        expect(b.state.draft.deposit, 54000);
        expect(b.state.draft.hasParking, isTrue);
        expect(b.state.draft.photoPaths, hasLength(2));
      },
    );
  });

  // ── 3. Upload then delete media ─────────────────────────────────────────────

  group('Step 3 — Media upload then delete', () {
    test('uploadMedia usecase returns uploaded URLs', () async {
      final repo = _FakeAddListingRepo();
      final uc = UploadListingMedia(repo);
      final result = await uc(const UploadListingMediaParams(
        listingId: 'l-1',
        filePaths: ['/local/photo.jpg'],
        isVideo: false,
      ));
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (urls) => expect(urls.first, contains('cdn.test')));
    });

    test('deleteMedia usecase calls repo and returns Right(null)', () async {
      final repo = _FakeAddListingRepo();
      final uc = DeleteListingMedia(repo);
      final result = await uc(const DeleteListingMediaParams(
          listingId: 'l-1', mediaId: 'media-42'));
      expect(result.isRight(), isTrue);
      expect(repo.mediaDeleted, isTrue);
      expect(repo.lastDeletedMediaId, 'media-42');
    });

    test('deleteMedia for different media items is independent', () async {
      final repo = _FakeAddListingRepo();
      final uc = DeleteListingMedia(repo);
      await uc(
          const DeleteListingMediaParams(listingId: 'l-1', mediaId: 'media-1'));
      await uc(
          const DeleteListingMediaParams(listingId: 'l-1', mediaId: 'media-2'));
      expect(repo.lastDeletedMediaId, 'media-2');
    });
  });

  // ── 4. Fetch single listing ─────────────────────────────────────────────────

  group('Step 4 — Fetch single listing detail', () {
    test('GetOwnerListing usecase returns correct listing', () async {
      final repo = _FakeDashboardRepo();
      final uc = GetOwnerListing(repo);
      final result = await uc('l-1');
      result.fold((_) => fail('expected right'), (l) {
        expect(l.id, 'l-1');
        expect(l.title, '2BHK Apartment');
        expect(l.status, OwnerListingStatus.approved);
      });
    });

    test('GetOwnerListing propagates Left on failure', () async {
      final uc = GetOwnerListing(_FailingRepo());
      final result = await uc('l-1');
      expect(result, const Left(NetworkFailure()));
    });
  });

  // ── 5. Edit listing fields ──────────────────────────────────────────────────

  group('Step 5 — Edit listing fields via ManageListingBloc', () {
    blocTest<ManageListingBloc, ManageListingState>(
      'Field change marks isDirty, save calls update and emits saved',
      build: () => _manageBloc(_FakeDashboardRepo()),
      act: (b) {
        b.add(const ManageListingFieldChanged(
            title: 'Updated Apartment', price: 25000));
        b.add(const ManageListingSaved());
      },
      expect: () => [
        predicate<ManageListingState>(
            (s) => s.title == 'Updated Apartment' && s.isDirty),
        predicate<ManageListingState>(
            (s) => s.status == ManageListingStatus.saving),
        predicate<ManageListingState>((s) =>
            s.status == ManageListingStatus.saved &&
            !s.isDirty &&
            s.message != null),
      ],
    );

    blocTest<ManageListingBloc, ManageListingState>(
      'Saving when not dirty emits no states',
      build: () => _manageBloc(_FakeDashboardRepo()),
      act: (b) => b.add(const ManageListingSaved()),
      expect: () => [],
    );
  });

  // ── 6. Change listing status ────────────────────────────────────────────────

  group('Step 6 — Change listing status to rented', () {
    blocTest<ManageListingBloc, ManageListingState>(
      'ManageListingStatusChanged(rented) emits saving → saved with message',
      build: () => _manageBloc(_FakeDashboardRepo()),
      act: (b) =>
          b.add(const ManageListingStatusChanged(OwnerListingStatus.rented)),
      expect: () => [
        predicate<ManageListingState>(
            (s) => s.status == ManageListingStatus.saving),
        predicate<ManageListingState>((s) =>
            s.status == ManageListingStatus.saved &&
            s.listing.status == OwnerListingStatus.rented &&
            s.message!.contains('Rented')),
      ],
    );

    blocTest<ManageListingBloc, ManageListingState>(
      'Re-publish from rented sets status back to approved',
      build: () => _manageBloc(_FakeDashboardRepo(listing: _kRentedListing)),
      act: (b) =>
          b.add(const ManageListingStatusChanged(OwnerListingStatus.approved)),
      expect: () => [
        predicate<ManageListingState>(
            (s) => s.status == ManageListingStatus.saving),
        predicate<ManageListingState>((s) =>
            s.status == ManageListingStatus.saved &&
            s.listing.status == OwnerListingStatus.approved),
      ],
    );
  });

  // ── 7. Boost listing ────────────────────────────────────────────────────────

  group('Step 7 — Boost listing via dashboard', () {
    test('BoostOwnerListing usecase calls repo boost and sets boostCalled',
        () async {
      final repo = _FakeDashboardRepo();
      final uc = BoostOwnerListing(repo);
      await uc('l-1');
      expect(repo.boostCalled, isTrue);
    });
  });

  // ── 8. Seeker interactions load ─────────────────────────────────────────────

  group('Step 8 — View seeker interactions', () {
    blocTest<SeekerInteractionsBloc, SeekerInteractionsState>(
      'SeekerInteractionsStarted loads interests and site visits',
      build: () => _seekerBloc(_FakeSeekerRepo()),
      act: (b) => b.add(const SeekerInteractionsStarted()),
      expect: () => [
        predicate<SeekerInteractionsState>(
            (s) => s.status == SeekerInteractionsStatus.loading),
        predicate<SeekerInteractionsState>((s) =>
            s.status == SeekerInteractionsStatus.loaded &&
            s.interests.isNotEmpty &&
            s.interests.first.id == 'i-1' &&
            s.siteVisits.isNotEmpty &&
            s.siteVisits.first.id == 'v-1'),
      ],
    );

    blocTest<SeekerInteractionsBloc, SeekerInteractionsState>(
      'Tab switch shows only pending visits in pendingVisits getter',
      build: () => _seekerBloc(_FakeSeekerRepo()),
      act: (b) async {
        b.add(const SeekerInteractionsStarted());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(const SeekerInteractionsTabChanged(
            SeekerInteractionsTab.siteVisits));
      },
      verify: (b) {
        expect(b.state.activeTab, SeekerInteractionsTab.siteVisits);
        expect(b.state.pendingVisits.length, 1);
        expect(b.state.pendingVisits.first.status, SiteVisitStatus.pending);
      },
    );
  });

  // ── 9. Respond to site visit ────────────────────────────────────────────────

  group('Step 9 — Respond to site visit', () {
    blocTest<SeekerInteractionsBloc, SeekerInteractionsState>(
      'Accept visit updates status and emits success message',
      build: () => _seekerBloc(_FakeSeekerRepo()),
      act: (b) async {
        b.add(const SeekerInteractionsStarted());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        b.add(const SeekerInteractionsVisitResponded(
          visitId: 'v-1',
          response: SiteVisitStatus.accepted,
        ));
      },
      verify: (b) {
        expect(b.state.message, isNotNull);
        expect(b.state.message, contains('accepted'));
        expect(b.state.respondingVisitIds.contains('v-1'), isFalse);
      },
    );

    test('RespondToSiteVisit usecase persists status via repo', () async {
      final repo = _FakeSeekerRepo();
      final uc = RespondToSiteVisit(repo);
      await uc(const RespondToSiteVisitParams(
          visitId: 'v-1', response: SiteVisitStatus.declined));
      expect(repo.lastRespondStatus, SiteVisitStatus.declined);
    });
  });

  // ── 10. Delete listing ──────────────────────────────────────────────────────

  group('Step 10 — Delete listing', () {
    blocTest<ManageListingBloc, ManageListingState>(
      'ManageListingDeleteRequested emits deleting → deleted',
      build: () => _manageBloc(_FakeDashboardRepo()),
      act: (b) => b.add(const ManageListingDeleteRequested()),
      expect: () => [
        predicate<ManageListingState>(
            (s) => s.status == ManageListingStatus.deleting),
        predicate<ManageListingState>(
            (s) => s.status == ManageListingStatus.deleted),
      ],
    );

    test('DeleteOwnerListing usecase sets deleteListingCalled in repo',
        () async {
      final repo = _FakeDashboardRepo();
      final uc = DeleteOwnerListing(repo);
      await uc('l-1');
      expect(repo.deleteListingCalled, isTrue);
    });
  });

  // ── Cross-cutting: profile update ───────────────────────────────────────────

  group('Profile update flow', () {
    blocTest<OwnerDashboardBloc, OwnerDashboardState>(
      'OwnerProfileUpdateRequested updates name and emits loaded',
      build: () => _dashboardBloc(_FakeDashboardRepo()),
      act: (b) =>
          b.add(const OwnerProfileUpdateRequested({'name': 'Alice Updated'})),
      expect: () => [
        predicate<OwnerDashboardState>(
            (s) => s.status == OwnerDashboardStatus.loading),
        predicate<OwnerDashboardState>((s) =>
            s.status == OwnerDashboardStatus.loaded &&
            s.profile != null &&
            s.message != null),
      ],
    );
  });

  // ── Refresh flow ────────────────────────────────────────────────────────────

  group('Dashboard refresh flow', () {
    blocTest<OwnerDashboardBloc, OwnerDashboardState>(
      'OwnerDashboardRefreshed does not emit loading state',
      build: () => _dashboardBloc(_FakeDashboardRepo()),
      act: (b) => b.add(const OwnerDashboardRefreshed()),
      expect: () => [
        predicate<OwnerDashboardState>(
            (s) => s.status == OwnerDashboardStatus.loaded),
      ],
    );
  });

  // ── Error paths ─────────────────────────────────────────────────────────────

  group('Error paths', () {
    blocTest<OwnerDashboardBloc, OwnerDashboardState>(
      'Dashboard emits failure when profile load fails',
      build: () => _dashboardBloc(_FailingRepo()),
      act: (b) => b.add(const OwnerDashboardStarted()),
      expect: () => [
        predicate<OwnerDashboardState>(
            (s) => s.status == OwnerDashboardStatus.loading),
        predicate<OwnerDashboardState>(
            (s) => s.status == OwnerDashboardStatus.failure),
      ],
    );

    blocTest<AddListingBloc, AddListingState>(
      'AddListingSubmitted emits failure when create fails',
      build: () => _addListingBloc(_FailingAddListingRepo()),
      act: (b) => b.add(const AddListingSubmitted()),
      expect: () => [
        predicate<AddListingState>((s) => s.status == AddListingStatus.loading),
        predicate<AddListingState>(
            (s) => s.status == AddListingStatus.failure && s.message != null),
      ],
    );

    blocTest<ManageListingBloc, ManageListingState>(
      'ManageListingDeleteRequested emits failure when delete fails',
      build: () => _manageBloc(_FailingRepo()),
      act: (b) => b.add(const ManageListingDeleteRequested()),
      expect: () => [
        predicate<ManageListingState>(
            (s) => s.status == ManageListingStatus.deleting),
        predicate<ManageListingState>(
            (s) => s.status == ManageListingStatus.failure),
      ],
    );

    blocTest<SeekerInteractionsBloc, SeekerInteractionsState>(
      'SeekerInteractionsStarted emits failure when interests load fails',
      build: () => _seekerBloc(_FailingSeekerRepo()),
      act: (b) => b.add(const SeekerInteractionsStarted()),
      expect: () => [
        predicate<SeekerInteractionsState>(
            (s) => s.status == SeekerInteractionsStatus.loading),
        predicate<SeekerInteractionsState>(
            (s) => s.status == SeekerInteractionsStatus.failure),
      ],
    );
  });
}

// ─── Always-failing repo stubs ────────────────────────────────────────────────

const _kNetFail = NetworkFailure();

class _FailingRepo implements OwnerDashboardRepository {
  @override
  Future<Either<Failure, OwnerProfile>> getProfile() async =>
      const Left(_kNetFail);
  @override
  Future<Either<Failure, OwnerProfile>> updateProfile(
          Map<String, dynamic> _) async =>
      const Left(_kNetFail);
  @override
  Future<Either<Failure, void>> deleteProfile() async => const Left(_kNetFail);
  @override
  Future<Either<Failure, List<OwnerListingEntity>>> getListings() async =>
      const Left(_kNetFail);
  @override
  Future<Either<Failure, OwnerListingEntity>> getListing(String _) async =>
      const Left(_kNetFail);
  @override
  Future<Either<Failure, List<OwnerBuyerInterestEntity>>>
      getInterests() async => const Left(_kNetFail);
  @override
  Future<Either<Failure, OwnerAnalyticsEntity>> getAnalytics() async =>
      const Left(_kNetFail);
  @override
  Future<Either<Failure, void>> boostListing(String _) async =>
      const Left(_kNetFail);
  @override
  Future<Either<Failure, void>> deleteListing(String _) async =>
      const Left(_kNetFail);
  @override
  Future<Either<Failure, OwnerListingEntity>> updateListing(
          String _, Map<String, dynamic> __) async =>
      const Left(_kNetFail);
  @override
  Future<Either<Failure, OwnerListingEntity>> updateListingStatus(
          String _, OwnerListingStatus __) async =>
      const Left(_kNetFail);
  @override
  Future<Either<Failure, OwnerListingEntity>> uploadListingMedia(
          String _, String __) async =>
      const Left(_kNetFail);
  @override
  Future<Either<Failure, void>> deleteListingMedia(
          String _, String __) async =>
      const Left(_kNetFail);
}

class _FailingAddListingRepo implements AddListingRepository {
  @override
  Future<Either<Failure, CreatedListingEntity>> createListing(
          AddListingDraftEntity _) async =>
      const Left(_kNetFail);
  @override
  Future<Either<Failure, List<String>>> uploadMedia(
          {required String listingId,
          required List<String> filePaths,
          required bool isVideo}) async =>
      const Left(_kNetFail);
  @override
  Future<Either<Failure, void>> deleteMedia(
          {required String listingId, required String mediaId}) async =>
      const Left(_kNetFail);
  @override
  Future<Either<Failure, Map<String, dynamic>>> generateAiContent(
          AddListingDraftEntity _) async =>
      const Left(_kNetFail);
}

class _FailingSeekerRepo implements SeekerInteractionsRepository {
  @override
  Future<Either<Failure, List<OwnerBuyerInterestEntity>>>
      getInterests() async => const Left(_kNetFail);
  @override
  Future<Either<Failure, List<OwnerSiteVisitEntity>>> getSiteVisits() async =>
      const Left(_kNetFail);
  @override
  Future<Either<Failure, OwnerSiteVisitEntity>> respondToSiteVisit(
          String visitId, SiteVisitStatus response) async =>
      const Left(_kNetFail);
}
