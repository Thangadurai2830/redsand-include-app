import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:flutter_app/core/theme/app_colors.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_listing_status.dart';
import 'package:flutter_app/features/seller/presentation/bloc/seller_dashboard_bloc.dart';
import 'package:flutter_app/features/seller/presentation/bloc/seller_leads_bloc.dart';
import 'package:flutter_app/features/seller/presentation/bloc/seller_listings_bloc.dart';
import 'package:flutter_app/features/seller/presentation/bloc/seller_profile_bloc.dart';
import 'package:flutter_app/features/seller/presentation/pages/seller_dashboard_page.dart';
import 'package:flutter_app/features/seller/presentation/pages/seller_leads_page.dart';
import 'package:flutter_app/features/seller/presentation/pages/seller_listings_page.dart';
import 'package:flutter_app/features/seller/presentation/pages/seller_profile_page.dart';

// ── Fake use-cases (imported from unit test helpers via path) ──────────────────
// We re-declare minimal fakes here so integration tests remain self-contained
// and don't depend on unit test fixtures at runtime.
import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/seller/domain/entities/create_listing_params.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_analytics_entity.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_buyer_inquiry_entity.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_lead_entity.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_listing_detail_entity.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_listing_entity.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_profile_entity.dart';
import 'package:flutter_app/features/seller/domain/repositories/seller_dashboard_repository.dart';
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

// ── Fixtures ──────────────────────────────────────────────────────────────────

final _kProfile = SellerProfileEntity(
  id: 'seller-1',
  name: 'Priya Sharma',
  email: 'priya@redsand.in',
  phone: '9876543210',
  avatarUrl: '',
  bio: 'Experienced seller.',
  city: 'Hyderabad',
  totalListings: 3,
  totalSold: 1,
  rating: 4.5,
  isVerified: true,
  memberSince: DateTime(2022),
);

const _kListing = SellerListingEntity(
  id: 'lst-1',
  title: '3BHK Apartment',
  locality: 'Banjara Hills',
  city: 'Hyderabad',
  imageUrl: '',
  price: 5000000,
  bedrooms: 3,
  interestedBuyersCount: 4,
  status: SellerListingStatus.approved,
  isFeatured: false,
);

final _kListingDetail = SellerListingDetailEntity(
  id: 'lst-1',
  title: '3BHK Apartment',
  description: 'Spacious apartment.',
  locality: 'Banjara Hills',
  city: 'Hyderabad',
  state: 'Telangana',
  price: 5000000,
  bedrooms: 3,
  bathrooms: 2,
  areaSqFt: 1400,
  propertyType: 'Apartment',
  status: SellerListingStatus.approved,
  isFeatured: false,
  media: const [],
  interestedBuyersCount: 4,
  listedAt: DateTime(2024, 1),
  updatedAt: DateTime(2024, 4),
);

final _kLead = SellerLeadEntity(
  id: 'lead-1',
  buyerName: 'Ravi Kumar',
  buyerEmail: 'ravi@buyer.com',
  buyerPhone: '9988776655',
  listingId: 'lst-1',
  listingTitle: '3BHK Apartment',
  offerAmount: 4800000,
  counterOfferAmount: null,
  status: 'open',
  message: 'Interested.',
  createdAt: DateTime(2024, 5),
);

const _kAnalytics = SellerAnalyticsEntity(
  totalListings: 3,
  totalInquiries: 8,
  totalViews: 120,
  totalLeads: 5,
  leadConversionRate: 0.5,
  featuredListings: 1,
  averageResponseMinutes: 30,
  statusBreakdown: {
    SellerListingStatus.approved: 2,
    SellerListingStatus.draft: 1,
    SellerListingStatus.pending: 0,
    SellerListingStatus.flagged: 0,
    SellerListingStatus.sold: 0,
  },
);

final _kInquiry = SellerBuyerInquiryEntity(
  id: 'inq-1',
  buyerName: 'John Doe',
  listingTitle: '3BHK Apartment',
  budget: '50L',
  phone: '9876543210',
  email: 'john@test.com',
  note: 'Looking to buy.',
  requestedAt: DateTime(2024, 5),
);

// ── Fake repository ───────────────────────────────────────────────────────────

class _FakeRepo implements SellerDashboardRepository {
  bool counterOfferSent = false;

  @override
  Future<Either<Failure, SellerProfileEntity>> getSellerProfile() async =>
      Right(_kProfile);

  @override
  Future<Either<Failure, List<SellerListingEntity>>> getListings() async =>
      const Right([_kListing]);

  @override
  Future<Either<Failure, SellerListingDetailEntity>> createListing(
          CreateListingParams p) async =>
      Right(_kListingDetail);

  @override
  Future<Either<Failure, SellerListingDetailEntity>> getListingDetail(
          String id) async =>
      Right(_kListingDetail);

  @override
  Future<Either<Failure, SellerListingDetailEntity>> updateListing(
          UpdateListingParams p) async =>
      Right(_kListingDetail);

  @override
  Future<Either<Failure, void>> deleteListing(String id) async =>
      const Right(null);

  @override
  Future<Either<Failure, SellerListingDetailEntity>> uploadListingMedia(
          UploadListingMediaParams p) async =>
      Right(_kListingDetail);

  @override
  Future<Either<Failure, void>> deleteListingMedia(
          DeleteListingMediaParams p) async =>
      const Right(null);

  @override
  Future<Either<Failure, List<SellerLeadEntity>>> getLeads() async =>
      Right([_kLead]);

  @override
  Future<Either<Failure, SellerLeadEntity>> sendCounterOffer(
      CounterOfferParams p) async {
    counterOfferSent = true;
    return Right(SellerLeadEntity(
      id: _kLead.id,
      buyerName: _kLead.buyerName,
      buyerEmail: _kLead.buyerEmail,
      buyerPhone: _kLead.buyerPhone,
      listingId: _kLead.listingId,
      listingTitle: _kLead.listingTitle,
      offerAmount: _kLead.offerAmount,
      counterOfferAmount: p.amount,
      status: 'counter_offered',
      message: p.message ?? '',
      createdAt: _kLead.createdAt,
    ));
  }

  @override
  Future<Either<Failure, SellerAnalyticsEntity>> getAnalytics() async =>
      const Right(_kAnalytics);

  @override
  Future<Either<Failure, List<SellerBuyerInquiryEntity>>>
      getInquiries() async => Right([_kInquiry]);

  @override
  Future<Either<Failure, void>> featureListing(String id) async =>
      const Right(null);
}

// ── Widget pump helpers ───────────────────────────────────────────────────────

Widget _pumpDashboard(_FakeRepo repo, {SellerDashboardBloc? bloc}) {
  final b = bloc ??
      SellerDashboardBloc(
        getSellerListings: GetSellerListings(repo),
        getSellerInquiries: GetSellerInquiries(repo),
        getSellerAnalytics: GetSellerAnalytics(repo),
        featureSellerListing: FeatureSellerListing(repo),
      );
  return BlocProvider.value(
    value: b..add(const SellerDashboardStarted()),
    child: const MaterialApp(home: SellerDashboardPage()),
  );
}

Widget _pumpListings(_FakeRepo repo) {
  return BlocProvider(
    create: (_) => SellerListingsBloc(
      getSellerListings: GetSellerListings(repo),
      createSellerListing: CreateSellerListing(repo),
      getSellerListingDetail: GetSellerListingDetail(repo),
      updateSellerListing: UpdateSellerListing(repo),
      deleteSellerListing: DeleteSellerListing(repo),
      uploadSellerListingMedia: UploadSellerListingMedia(repo),
      deleteSellerListingMedia: DeleteSellerListingMedia(repo),
    )..add(const SellerListingsStarted()),
    child: const MaterialApp(home: SellerListingsPage()),
  );
}

Widget _pumpLeads(_FakeRepo repo) {
  return BlocProvider(
    create: (_) => SellerLeadsBloc(
      getSellerLeads: GetSellerLeads(repo),
      sendCounterOffer: SendCounterOffer(repo),
    )..add(const SellerLeadsStarted()),
    child: const MaterialApp(home: SellerLeadsPage()),
  );
}

Widget _pumpProfile(_FakeRepo repo) {
  return BlocProvider(
    create: (_) => SellerProfileBloc(
      getSellerProfile: GetSellerProfile(repo),
    )..add(const SellerProfileStarted()),
    child: const MaterialApp(home: SellerProfilePage()),
  );
}

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // ── Dashboard page ─────────────────────────────────────────────────────────

  group('Seller Dashboard page', () {
    testWidgets('renders AppBar with correct title', (tester) async {
      await tester.pumpWidget(_pumpDashboard(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('Seller Dashboard'), findsOneWidget);
    });

    testWidgets('renders hero section after data loads', (tester) async {
      await tester.pumpWidget(_pumpDashboard(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('Your sales portfolio'), findsOneWidget);
    });

    testWidgets('renders listings count metric in hero', (tester) async {
      await tester.pumpWidget(_pumpDashboard(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('Listings'), findsWidgets);
    });

    testWidgets('renders Quick Actions section', (tester) async {
      await tester.pumpWidget(_pumpDashboard(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('Quick Actions'), findsOneWidget);
    });

    testWidgets('renders My Listings section header', (tester) async {
      await tester.pumpWidget(_pumpDashboard(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('My Listings'), findsWidgets);
    });

    testWidgets('renders Analytics section', (tester) async {
      await tester.pumpWidget(_pumpDashboard(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('Analytics'), findsOneWidget);
    });

    testWidgets('refresh button is present', (tester) async {
      await tester.pumpWidget(_pumpDashboard(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    });

    testWidgets('status filter chips are rendered', (tester) async {
      await tester.pumpWidget(_pumpDashboard(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('All'), findsWidgets);
    });

    testWidgets('listing card shows listing title', (tester) async {
      await tester.pumpWidget(_pumpDashboard(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('3BHK Apartment'), findsWidgets);
    });

    testWidgets('analytics card shows Views metric', (tester) async {
      await tester.pumpWidget(_pumpDashboard(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('Views'), findsOneWidget);
    });

    testWidgets('shows loading indicator initially', (tester) async {
      final repo = _FakeRepo();
      final bloc = SellerDashboardBloc(
        getSellerListings: GetSellerListings(repo),
        getSellerInquiries: GetSellerInquiries(repo),
        getSellerAnalytics: GetSellerAnalytics(repo),
        featureSellerListing: FeatureSellerListing(repo),
      );
      await tester.pumpWidget(_pumpDashboard(repo, bloc: bloc));
      await tester.pump();
      expect(
        find.byType(CircularProgressIndicator),
        findsAny,
      );
    });
  });

  // ── Listings page ──────────────────────────────────────────────────────────

  group('Seller Listings page', () {
    testWidgets('renders My Listings AppBar', (tester) async {
      await tester.pumpWidget(_pumpListings(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('My Listings'), findsOneWidget);
    });

    testWidgets('shows add listing button', (tester) async {
      await tester.pumpWidget(_pumpListings(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.add_rounded), findsOneWidget);
    });

    testWidgets('shows listing card with title', (tester) async {
      await tester.pumpWidget(_pumpListings(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('3BHK Apartment'), findsOneWidget);
    });

    testWidgets('shows status badge on listing card', (tester) async {
      await tester.pumpWidget(_pumpListings(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('Approved'), findsOneWidget);
    });

    testWidgets('status filter chips are rendered', (tester) async {
      await tester.pumpWidget(_pumpListings(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);
    });

    testWidgets('tapping add opens create listing sheet', (tester) async {
      await tester.pumpWidget(_pumpListings(_FakeRepo()));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      expect(find.text('New Listing'), findsOneWidget);
    });

    testWidgets('tapping edit icon opens edit sheet', (tester) async {
      await tester.pumpWidget(_pumpListings(_FakeRepo()));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();
      expect(find.text('Edit Listing'), findsOneWidget);
    });

    testWidgets('tapping status chip filters listings', (tester) async {
      await tester.pumpWidget(_pumpListings(_FakeRepo()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Draft'));
      await tester.pumpAndSettle();
      expect(find.text('No listings found'), findsOneWidget);
    });
  });

  // ── Leads page ─────────────────────────────────────────────────────────────

  group('Seller Leads page', () {
    testWidgets('renders Sales Leads AppBar', (tester) async {
      await tester.pumpWidget(_pumpLeads(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('Sales Leads'), findsOneWidget);
    });

    testWidgets('renders lead card with buyer name', (tester) async {
      await tester.pumpWidget(_pumpLeads(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('Ravi Kumar'), findsOneWidget);
    });

    testWidgets('renders offer amount on lead card', (tester) async {
      await tester.pumpWidget(_pumpLeads(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.textContaining('4800000'), findsOneWidget);
    });

    testWidgets('renders open status chip', (tester) async {
      await tester.pumpWidget(_pumpLeads(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('counter offer button is visible', (tester) async {
      await tester.pumpWidget(_pumpLeads(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('Send Counter Offer'), findsOneWidget);
    });

    testWidgets('tapping counter offer button opens sheet', (tester) async {
      await tester.pumpWidget(_pumpLeads(_FakeRepo()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send Counter Offer'));
      await tester.pumpAndSettle();
      expect(find.text('Counter offer amount (₹)'), findsOneWidget);
    });

    testWidgets('refresh button is present', (tester) async {
      await tester.pumpWidget(_pumpLeads(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    });
  });

  // ── Profile page ───────────────────────────────────────────────────────────

  group('Seller Profile page', () {
    testWidgets('renders Seller Profile AppBar', (tester) async {
      await tester.pumpWidget(_pumpProfile(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('Seller Profile'), findsOneWidget);
    });

    testWidgets('shows seller name in hero', (tester) async {
      await tester.pumpWidget(_pumpProfile(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('Priya Sharma'), findsOneWidget);
    });

    testWidgets('shows verified badge when seller is verified', (tester) async {
      await tester.pumpWidget(_pumpProfile(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.verified_rounded), findsOneWidget);
    });

    testWidgets('shows stat cards for listings, sold, rating', (tester) async {
      await tester.pumpWidget(_pumpProfile(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('Listings'), findsOneWidget);
      expect(find.text('Sold'), findsOneWidget);
      expect(find.text('Rating'), findsOneWidget);
    });

    testWidgets('shows correct listing count', (tester) async {
      await tester.pumpWidget(_pumpProfile(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('3'), findsWidgets);
    });

    testWidgets('shows email in contact section', (tester) async {
      await tester.pumpWidget(_pumpProfile(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('priya@redsand.in'), findsOneWidget);
    });

    testWidgets('shows city in hero card', (tester) async {
      await tester.pumpWidget(_pumpProfile(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.text('Hyderabad'), findsOneWidget);
    });

    testWidgets('refresh button is present', (tester) async {
      await tester.pumpWidget(_pumpProfile(_FakeRepo()));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    });
  });

  // ── AppColors consistency ──────────────────────────────────────────────────

  group('AppColors used in seller UI', () {
    test('deepRoyalPurple is correct hex', () {
      expect(AppColors.deepRoyalPurple.value,
          equals(const Color(0xFF5B3FD6).value));
    });

    test('mainPurple is correct hex', () {
      expect(AppColors.mainPurple.value, equals(const Color(0xFF6C63FF).value));
    });

    test('mintGreen is correct hex', () {
      expect(AppColors.mintGreen.value, equals(const Color(0xFF37D6B5).value));
    });
  });

  // ── SellerListingStatus labels ─────────────────────────────────────────────

  group('SellerListingStatus labels', () {
    test('all statuses have correct labels', () {
      expect(SellerListingStatus.draft.label, 'Draft');
      expect(SellerListingStatus.pending.label, 'Pending');
      expect(SellerListingStatus.approved.label, 'Approved');
      expect(SellerListingStatus.flagged.label, 'Flagged');
      expect(SellerListingStatus.sold.label, 'Sold');
    });
  });
}
