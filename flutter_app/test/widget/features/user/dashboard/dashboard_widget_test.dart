// Widget tests for dashboard widgets.
// Tests rendering, callbacks, and state-driven UI changes for every
// widget in lib/features/user/dashboard/presentation/widgets/.

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/user/home/domain/entities/blog_article_entity.dart';
import 'package:flutter_app/features/user/home/domain/entities/investment_opportunity_entity.dart';
import 'package:flutter_app/features/user/home/domain/entities/listing_entity.dart';
import 'package:flutter_app/features/user/home/domain/entities/search_params.dart';
import 'package:flutter_app/features/user/home/domain/entities/search_suggestion_entity.dart';
import 'package:flutter_app/features/user/home/domain/entities/seller_entity.dart';
import 'package:flutter_app/features/user/home/domain/repositories/home_repository.dart';
import 'package:flutter_app/features/user/home/domain/usecases/get_home_data.dart';
import 'package:flutter_app/features/user/home/presentation/bloc/home_bloc.dart';
import 'package:flutter_app/features/user/home/presentation/bloc/home_state.dart';
import 'package:flutter_app/core/services/location_service.dart';
import 'package:flutter_app/features/shared/profile/domain/entities/user_profile.dart';
import 'package:flutter_app/features/shared/profile/domain/entities/site_visit_record.dart';
import 'package:flutter_app/features/shared/profile/domain/entities/profile_update_request.dart';
import 'package:flutter_app/features/shared/profile/domain/repositories/profile_repository.dart';
import 'package:flutter_app/features/shared/profile/domain/usecases/cancel_site_visit.dart';
import 'package:flutter_app/features/shared/profile/domain/usecases/delete_account.dart';
import 'package:flutter_app/features/shared/profile/domain/usecases/get_profile.dart';
import 'package:flutter_app/features/shared/profile/domain/usecases/get_site_visits.dart';
import 'package:flutter_app/features/shared/profile/domain/usecases/update_profile.dart';
import 'package:flutter_app/features/shared/profile/domain/usecases/update_site_visit_status.dart';
import 'package:flutter_app/features/shared/profile/presentation/bloc/profile_bloc.dart';
import 'package:flutter_app/features/shared/profile/presentation/bloc/profile_state.dart';
import 'package:flutter_app/features/user/dashboard/presentation/widgets/dashboard_error_state.dart';
import 'package:flutter_app/features/user/dashboard/presentation/widgets/dashboard_featured_properties.dart';
import 'package:flutter_app/features/user/dashboard/presentation/widgets/dashboard_hero_banner.dart';
import 'package:flutter_app/features/user/dashboard/presentation/widgets/dashboard_investment_section.dart';
import 'package:flutter_app/features/user/dashboard/presentation/widgets/dashboard_next_step_card.dart';
import 'package:flutter_app/features/user/dashboard/presentation/widgets/dashboard_post_listing_banner.dart';
import 'package:flutter_app/features/user/dashboard/presentation/widgets/dashboard_property_categories.dart';
import 'package:flutter_app/features/user/dashboard/presentation/widgets/dashboard_recommended_projects.dart';
import 'package:flutter_app/features/user/dashboard/presentation/widgets/dashboard_stats_strip.dart';

// ── Seeded bloc ───────────────────────────────────────────────────────────────
// A minimal HomeBloc subclass that starts in a given state and ignores events,
// so widget tests can verify rendering without triggering real async work.
class _SeededHomeBloc extends HomeBloc {
  _SeededHomeBloc(HomeState seed)
      : super(
          getFeaturedListings: const _FakeFeatured(Right([])),
          getRecommendedListings: const _FakeRecommended(Right([])),
          searchListings: const _FakeSearch(Right([])),
          getSearchSuggestions: const _FakeSuggestions(Right([])),
          getReputedSellers: const _FakeGetReputedSellers(Right([])),
          getBlogArticles: const _FakeGetBlogArticles(Right([])),
          getInvestmentOpportunities:
              const _FakeGetInvestmentOpportunities(Right([])),
          locationService: LocationService(),
        ) {
    emit(seed);
  }
}

// ── Fakes ─────────────────────────────────────────────────────────────────────

class _FakeFeatured implements GetFeaturedListings {
  final Either<Failure, List<ListingEntity>> result;
  const _FakeFeatured(this.result);
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<ListingEntity>>> call(ListingParams p) async =>
      result;
}

class _FakeRecommended implements GetRecommendedListings {
  final Either<Failure, List<ListingEntity>> result;
  const _FakeRecommended(this.result);
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<ListingEntity>>> call(ListingParams p) async =>
      result;
}

class _FakeSearch implements SearchListings {
  final Either<Failure, List<ListingEntity>> result;
  const _FakeSearch(this.result);
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<ListingEntity>>> call(SearchParams p) async =>
      result;
}

class _FakeSuggestions implements GetSearchSuggestions {
  final Either<Failure, List<SearchSuggestionEntity>> result;
  const _FakeSuggestions(this.result);
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<SearchSuggestionEntity>>> call(
          SuggestionParams p) async =>
      result;
}

class _FakeGetReputedSellers implements GetReputedSellers {
  final Either<Failure, List<SellerEntity>> result;
  const _FakeGetReputedSellers(this.result);
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<SellerEntity>>> call(NoParams p) async => result;
}

class _FakeGetBlogArticles implements GetBlogArticles {
  final Either<Failure, List<BlogArticleEntity>> result;
  const _FakeGetBlogArticles(this.result);
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<BlogArticleEntity>>> call(NoParams p) async =>
      result;
}

class _FakeGetInvestmentOpportunities implements GetInvestmentOpportunities {
  final Either<Failure, List<InvestmentOpportunityEntity>> result;
  const _FakeGetInvestmentOpportunities(this.result);
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<InvestmentOpportunityEntity>>> call(
          NoParams p) async =>
      result;
}

class _FakeGetProfile implements GetProfile {
  final Either<Failure, UserProfile> result;
  const _FakeGetProfile(this.result);
  @override
  ProfileRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, UserProfile>> call(NoParams p) async => result;
}

class _FakeUpdateProfile implements UpdateProfile {
  final Either<Failure, UserProfile> result;
  const _FakeUpdateProfile(this.result);
  @override
  ProfileRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, UserProfile>> call(ProfileUpdateRequest p) async =>
      result;
}

class _FakeGetVisits implements GetSiteVisits {
  final Either<Failure, List<SiteVisitRecord>> result;
  const _FakeGetVisits(this.result);
  @override
  ProfileRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<SiteVisitRecord>>> call(NoParams p) async =>
      result;
}

class _FakeCancelSiteVisit implements CancelSiteVisit {
  @override
  ProfileRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, void>> call(String visitId) async => const Right(null);
}

class _FakeUpdateSiteVisitStatus implements UpdateSiteVisitStatus {
  @override
  ProfileRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, SiteVisitRecord>> call(
          String visitId, String status) async =>
      const Left(NetworkFailure());
}

class _FakeDeleteAccount implements DeleteAccount {
  @override
  ProfileRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, void>> call() async => const Right(null);
}

// ── Fixture helpers ───────────────────────────────────────────────────────────

UserProfile _profile({String name = 'Arjun Sharma'}) => UserProfile(
      fullName: name,
      email: 'test@redsand.in',
      phone: '9876543210',
      address: '123 Main St',
      avatarUrl: '',
    );

ListingEntity _listing({
  String id = 'l-1',
  double price = 25000,
  bool isPremium = false,
  bool isBoosted = false,
}) =>
    ListingEntity(
      id: id,
      title: 'Test Listing $id',
      locality: 'Indiranagar',
      city: 'Bangalore',
      price: price,
      type: 'apartment',
      listingFor: 'rent',
      imageUrl: 'https://example.com/img.png',
      isPremium: isPremium,
      isBoosted: isBoosted,
      bedrooms: 2,
      areaSqft: 950,
    );

// Wraps a widget with MaterialApp so it can render Text, Icons, etc.
Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

// Wraps a widget with MaterialApp + HomeBloc for widgets that use BlocBuilder<HomeBloc>.
Widget _wrapWithHomeBloc(Widget child, {HomeState? seed}) => MaterialApp(
      home: BlocProvider<HomeBloc>(
        create: (_) => _SeededHomeBloc(seed ?? const HomeInitial()),
        child: Scaffold(body: child),
      ),
    );

ProfileBloc _makeProfileBloc({UserProfile? profile}) => ProfileBloc(
      getProfile: _FakeGetProfile(
          profile != null ? Right(profile) : const Left(NetworkFailure())),
      updateProfile: _FakeUpdateProfile(Right(_profile())),
      getSiteVisits: const _FakeGetVisits(Right([])),
      cancelSiteVisit: _FakeCancelSiteVisit(),
      updateSiteVisitStatus: _FakeUpdateSiteVisitStatus(),
      deleteAccount: _FakeDeleteAccount(),
    );

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
// ── DashboardErrorState ───────────────────────────────────────────────────────

  group('DashboardErrorState', () {
    testWidgets('shows dashboard unavailable title', (tester) async {
      await tester.pumpWidget(_wrap(
        DashboardErrorState(message: 'Network issue', onRetry: () {}),
      ));
      expect(find.text('Dashboard unavailable'), findsOneWidget);
    });

    testWidgets('shows provided error message', (tester) async {
      await tester.pumpWidget(_wrap(
        DashboardErrorState(message: 'Network issue', onRetry: () {}),
      ));
      expect(find.text('Network issue'), findsOneWidget);
    });

    testWidgets('shows Try again button', (tester) async {
      await tester.pumpWidget(_wrap(
        DashboardErrorState(message: 'err', onRetry: () {}),
      ));
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('calls onRetry when Try again is tapped', (tester) async {
      var called = false;
      await tester.pumpWidget(_wrap(
        DashboardErrorState(message: 'err', onRetry: () => called = true),
      ));
      await tester.tap(find.text('Try again'));
      expect(called, isTrue);
    });

    testWidgets('renders error icon', (tester) async {
      await tester.pumpWidget(_wrap(
        DashboardErrorState(message: 'err', onRetry: () {}),
      ));
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    });
  });

// ── DashboardHeroBanner ───────────────────────────────────────────────────────

  group('DashboardHeroBanner', () {
    testWidgets('greets user by first name', (tester) async {
      await tester.pumpWidget(_wrapWithHomeBloc(DashboardHeroBanner(
        profile: _profile(name: 'Priya Nair'),
        listingFor: 'rent',
        onSearch: (_, __) {},
        onListingForChanged: (_) {},
      )));
      expect(find.text('Hi, Priya'), findsOneWidget);
    });

    testWidgets('shows Hi, there when profile is null', (tester) async {
      await tester.pumpWidget(_wrapWithHomeBloc(DashboardHeroBanner(
        profile: null,
        listingFor: 'rent',
        onSearch: (_, __) {},
        onListingForChanged: (_) {},
      )));
      expect(find.text('Hi, there'), findsOneWidget);
    });

    testWidgets('shows Buy, Rent, Co-living chips', (tester) async {
      await tester.pumpWidget(_wrapWithHomeBloc(DashboardHeroBanner(
        profile: null,
        listingFor: 'rent',
        onSearch: (_, __) {},
        onListingForChanged: (_) {},
      )));
      expect(find.text('Buy'), findsOneWidget);
      expect(find.text('Rent'), findsOneWidget);
      expect(find.text('Co-living'), findsOneWidget);
    });

    testWidgets('calls onListingForChanged when Buy chip tapped',
        (tester) async {
      String? changed;
      await tester.pumpWidget(_wrapWithHomeBloc(DashboardHeroBanner(
        profile: null,
        listingFor: 'rent',
        onSearch: (_, __) {},
        onListingForChanged: (v) => changed = v,
      )));
      await tester.tap(find.text('Buy'));
      expect(changed, 'buy');
    });

    testWidgets('calls onListingForChanged when Co-living chip tapped',
        (tester) async {
      String? changed;
      await tester.pumpWidget(_wrapWithHomeBloc(DashboardHeroBanner(
        profile: null,
        listingFor: 'buy',
        onSearch: (_, __) {},
        onListingForChanged: (v) => changed = v,
      )));
      await tester.tap(find.text('Co-living'));
      expect(changed, 'pg');
    });

    testWidgets('calls onSearch with query when Search button tapped',
        (tester) async {
      String? capturedQuery;
      await tester.pumpWidget(_wrapWithHomeBloc(DashboardHeroBanner(
        profile: null,
        listingFor: 'rent',
        onSearch: (q, _) => capturedQuery = q,
        onListingForChanged: (_) {},
      )));
      await tester.enterText(find.byType(TextField), 'Whitefield');
      await tester.tap(find.text('Search'));
      expect(capturedQuery, 'Whitefield');
    });

    testWidgets('does not call onSearch when query is empty', (tester) async {
      var searchCalled = false;
      await tester.pumpWidget(_wrapWithHomeBloc(DashboardHeroBanner(
        profile: null,
        listingFor: 'rent',
        onSearch: (_, __) => searchCalled = true,
        onListingForChanged: (_) {},
      )));
      await tester.tap(find.text('Search'));
      expect(searchCalled, isFalse);
    });

    testWidgets('passes current listingFor to onSearch callback',
        (tester) async {
      String? capturedListingFor;
      await tester.pumpWidget(_wrapWithHomeBloc(DashboardHeroBanner(
        profile: null,
        listingFor: 'buy',
        onSearch: (_, lf) => capturedListingFor = lf,
        onListingForChanged: (_) {},
      )));
      await tester.enterText(find.byType(TextField), 'Villa');
      await tester.tap(find.text('Search'));
      expect(capturedListingFor, 'buy');
    });

    testWidgets('clears text field after search', (tester) async {
      await tester.pumpWidget(_wrapWithHomeBloc(DashboardHeroBanner(
        profile: null,
        listingFor: 'rent',
        onSearch: (_, __) {},
        onListingForChanged: (_) {},
      )));
      await tester.enterText(find.byType(TextField), 'Koramangala');
      await tester.tap(find.text('Search'));
      await tester.pump();
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller?.text, '');
    });
  });

// ── DashboardNextStepCard ─────────────────────────────────────────────────────

  group('DashboardNextStepCard', () {
    testWidgets('shows Review your saved homes title', (tester) async {
      await tester.pumpWidget(_wrap(DashboardNextStepCard(onTap: () {})));
      expect(find.text('Review your saved homes'), findsOneWidget);
    });

    testWidgets('shows browse description', (tester) async {
      await tester.pumpWidget(_wrap(DashboardNextStepCard(onTap: () {})));
      expect(find.textContaining('Browse new properties'), findsOneWidget);
    });

    testWidgets('calls onTap when card is tapped', (tester) async {
      var tapped = false;
      await tester
          .pumpWidget(_wrap(DashboardNextStepCard(onTap: () => tapped = true)));
      await tester.tap(find.byType(GestureDetector).first);
      expect(tapped, isTrue);
    });
  });

// ── DashboardStatsStrip ───────────────────────────────────────────────────────

  group('DashboardStatsStrip', () {
    testWidgets('shows Profile, Visits, Support labels', (tester) async {
      await tester.pumpWidget(_wrap(const DashboardStatsStrip(
        visitCount: 0,
        completeness: 0,
      )));
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Visits'), findsOneWidget);
      expect(find.text('Support'), findsOneWidget);
    });

    testWidgets('shows visit count correctly', (tester) async {
      await tester.pumpWidget(_wrap(const DashboardStatsStrip(
        visitCount: 7,
        completeness: 0,
      )));
      expect(find.text('7'), findsOneWidget);
    });

    testWidgets('shows completeness as percentage', (tester) async {
      await tester.pumpWidget(_wrap(const DashboardStatsStrip(
        visitCount: 0,
        completeness: 60,
      )));
      expect(find.text('60%'), findsOneWidget);
    });

    testWidgets('shows 24/7 support value', (tester) async {
      await tester.pumpWidget(_wrap(const DashboardStatsStrip(
        visitCount: 0,
        completeness: 0,
      )));
      expect(find.text('24/7'), findsOneWidget);
    });
  });

// ── DashboardPropertyCategories ───────────────────────────────────────────────

  group('DashboardPropertyCategories', () {
    testWidgets('shows What are you looking for? heading', (tester) async {
      await tester.pumpWidget(
          _wrap(DashboardPropertyCategories(onCategoryTap: (_) {})));
      expect(find.text('What are you looking for?'), findsOneWidget);
    });

    testWidgets('shows all 6 category labels', (tester) async {
      await tester.pumpWidget(
          _wrap(DashboardPropertyCategories(onCategoryTap: (_) {})));
      await tester.pumpAndSettle();
      for (final label in [
        'House',
        'Villa',
        'Apartment',
        'Farm House',
        'Plot',
        'Commercial'
      ]) {
        expect(find.text(label), findsOneWidget,
            reason: '$label should be visible');
      }
    });

    testWidgets('calls onCategoryTap with "house" when House tapped',
        (tester) async {
      String? tapped;
      await tester.pumpWidget(_wrap(DashboardPropertyCategories(
        onCategoryTap: (t) => tapped = t,
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.text('House'));
      expect(tapped, 'house');
    });

    testWidgets('calls onCategoryTap with "villa" when Villa tapped',
        (tester) async {
      String? tapped;
      await tester.pumpWidget(_wrap(DashboardPropertyCategories(
        onCategoryTap: (t) => tapped = t,
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Villa'));
      expect(tapped, 'villa');
    });

    testWidgets('calls onCategoryTap with "apartment" when Apartment tapped',
        (tester) async {
      String? tapped;
      await tester.pumpWidget(_wrap(DashboardPropertyCategories(
        onCategoryTap: (t) => tapped = t,
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apartment'));
      expect(tapped, 'apartment');
    });

    testWidgets('calls onCategoryTap with "farmhouse" when Farm House tapped',
        (tester) async {
      String? tapped;
      await tester.pumpWidget(_wrap(DashboardPropertyCategories(
        onCategoryTap: (t) => tapped = t,
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Farm House'));
      expect(tapped, 'farmhouse');
    });

    testWidgets('calls onCategoryTap with "plot" when Plot tapped',
        (tester) async {
      String? tapped;
      await tester.pumpWidget(_wrap(DashboardPropertyCategories(
        onCategoryTap: (t) => tapped = t,
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plot'));
      expect(tapped, 'plot');
    });

    testWidgets('calls onCategoryTap with "commercial" when Commercial tapped',
        (tester) async {
      String? tapped;
      await tester.pumpWidget(_wrap(DashboardPropertyCategories(
        onCategoryTap: (t) => tapped = t,
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Commercial'));
      expect(tapped, 'commercial');
    });

    testWidgets('shows Handpicked for you subtitle', (tester) async {
      await tester.pumpWidget(
          _wrap(DashboardPropertyCategories(onCategoryTap: (_) {})));
      expect(find.text('Handpicked for you.'), findsOneWidget);
    });
  });

// ── DashboardFeaturedProperties ───────────────────────────────────────────────

  group('DashboardFeaturedProperties', () {
    testWidgets('shows Featured Properties heading', (tester) async {
      await tester.pumpWidget(_wrap(DashboardFeaturedProperties(
        listings: const [],
        isLoading: false,
        onTap: (_) {},
      )));
      expect(find.text('Featured Properties'), findsOneWidget);
    });

    testWidgets('shows empty message when listings are empty', (tester) async {
      await tester.pumpWidget(_wrap(DashboardFeaturedProperties(
        listings: const [],
        isLoading: false,
        onTap: (_) {},
      )));
      expect(find.text('No featured properties right now.'), findsOneWidget);
    });

    testWidgets('shows listing title when listings provided', (tester) async {
      await tester.pumpWidget(_wrap(DashboardFeaturedProperties(
        listings: [_listing(id: 'f-1')],
        isLoading: false,
        onTap: (_) {},
      )));
      await tester.pump();
      expect(find.text('Test Listing f-1'), findsOneWidget);
    });

    testWidgets('shows loading placeholders when isLoading is true',
        (tester) async {
      await tester.pumpWidget(_wrap(DashboardFeaturedProperties(
        listings: const [],
        isLoading: true,
        onTap: (_) {},
      )));
      // Loading carousel renders 3 placeholder containers — widget tree has ListView
      expect(find.byType(ListView), findsOneWidget);
    });

    testWidgets('calls onTap with correct listing when card tapped',
        (tester) async {
      ListingEntity? tapped;
      final listing = _listing(id: 'tap-test');
      await tester.pumpWidget(_wrap(DashboardFeaturedProperties(
        listings: [listing],
        isLoading: false,
        onTap: (l) => tapped = l,
      )));
      await tester.pump();
      await tester.tap(find.text('Test Listing tap-test'));
      expect(tapped?.id, 'tap-test');
    });

    testWidgets('shows See all link when onSeeAll provided', (tester) async {
      await tester.pumpWidget(_wrap(DashboardFeaturedProperties(
        listings: const [],
        isLoading: false,
        onTap: (_) {},
        onSeeAll: () {},
      )));
      expect(find.text('See all'), findsOneWidget);
    });

    testWidgets('calls onSeeAll when See all tapped', (tester) async {
      var called = false;
      await tester.pumpWidget(_wrap(DashboardFeaturedProperties(
        listings: const [],
        isLoading: false,
        onTap: (_) {},
        onSeeAll: () => called = true,
      )));
      await tester.tap(find.text('See all'));
      expect(called, isTrue);
    });

    testWidgets('shows VERIFIED badge for premium listing', (tester) async {
      await tester.pumpWidget(_wrap(DashboardFeaturedProperties(
        listings: [_listing(id: 'p-1', isPremium: true)],
        isLoading: false,
        onTap: (_) {},
      )));
      await tester.pump();
      expect(find.text('VERIFIED'), findsOneWidget);
    });

    testWidgets('formats price in lakhs correctly', (tester) async {
      await tester.pumpWidget(_wrap(DashboardFeaturedProperties(
        listings: [_listing(id: 'price-l', price: 5000000)],
        isLoading: false,
        onTap: (_) {},
      )));
      await tester.pump();
      expect(find.text('₹50.0 L'), findsOneWidget);
    });

    testWidgets('formats price in crores correctly', (tester) async {
      await tester.pumpWidget(_wrap(DashboardFeaturedProperties(
        listings: [_listing(id: 'price-cr', price: 20000000)],
        isLoading: false,
        onTap: (_) {},
      )));
      await tester.pump();
      expect(find.text('₹2.00 Cr'), findsOneWidget);
    });
  });

// ── DashboardRecommendedProjects ──────────────────────────────────────────────

  group('DashboardRecommendedProjects', () {
    testWidgets('shows Recommended Projects heading', (tester) async {
      await tester.pumpWidget(_wrap(DashboardRecommendedProjects(
        listings: const [],
        isLoading: false,
        onTap: (_) {},
      )));
      expect(find.text('Recommended Projects'), findsOneWidget);
    });

    testWidgets('shows no recommendations message when empty', (tester) async {
      await tester.pumpWidget(_wrap(DashboardRecommendedProjects(
        listings: const [],
        isLoading: false,
        onTap: (_) {},
      )));
      expect(find.text('No recommendations yet.'), findsOneWidget);
    });

    testWidgets('shows listing title when provided', (tester) async {
      await tester.pumpWidget(_wrap(DashboardRecommendedProjects(
        listings: [_listing(id: 'rec-1')],
        isLoading: false,
        onTap: (_) {},
      )));
      await tester.pump();
      expect(find.text('Test Listing rec-1'), findsOneWidget);
    });

    testWidgets('shows HOT badge for boosted listing', (tester) async {
      await tester.pumpWidget(_wrap(DashboardRecommendedProjects(
        listings: [_listing(id: 'hot-1', isBoosted: true)],
        isLoading: false,
        onTap: (_) {},
      )));
      await tester.pump();
      expect(find.text('HOT'), findsOneWidget);
    });

    testWidgets('does not show HOT badge for non-boosted listing',
        (tester) async {
      await tester.pumpWidget(_wrap(DashboardRecommendedProjects(
        listings: [_listing(id: 'cold-1', isBoosted: false)],
        isLoading: false,
        onTap: (_) {},
      )));
      await tester.pump();
      expect(find.text('HOT'), findsNothing);
    });

    testWidgets('calls onTap with correct listing when card tapped',
        (tester) async {
      ListingEntity? tapped;
      final listing = _listing(id: 'rec-tap');
      await tester.pumpWidget(_wrap(DashboardRecommendedProjects(
        listings: [listing],
        isLoading: false,
        onTap: (l) => tapped = l,
      )));
      await tester.pump();
      await tester.tap(find.text('Test Listing rec-tap'));
      expect(tapped?.id, 'rec-tap');
    });

    testWidgets('shows loading state when isLoading true', (tester) async {
      await tester.pumpWidget(_wrap(DashboardRecommendedProjects(
        listings: const [],
        isLoading: true,
        onTap: (_) {},
      )));
      expect(find.byType(ListView), findsOneWidget);
    });

    testWidgets('shows location for listing', (tester) async {
      await tester.pumpWidget(_wrap(DashboardRecommendedProjects(
        listings: [_listing(id: 'loc-1')],
        isLoading: false,
        onTap: (_) {},
      )));
      await tester.pump();
      expect(find.textContaining('Indiranagar'), findsOneWidget);
    });
  });

// ── DashboardPostListingBanner ─────────────────────────────────────────────────

  group('DashboardPostListingBanner', () {
    testWidgets('shows LIST ALL TYPE OF YOUR PROPERTIES text', (tester) async {
      await tester.pumpWidget(_wrap(
        DashboardPostListingBanner(onPostProperty: () {}),
      ));
      expect(find.textContaining('LIST ALL TYPE OF YOUR PROPERTIES'),
          findsOneWidget);
    });

    testWidgets('shows FREE badge', (tester) async {
      await tester.pumpWidget(_wrap(
        DashboardPostListingBanner(onPostProperty: () {}),
      ));
      expect(find.text('FREE'), findsOneWidget);
    });

    testWidgets('shows Post Listing for Free button', (tester) async {
      await tester.pumpWidget(_wrap(
        DashboardPostListingBanner(onPostProperty: () {}),
      ));
      expect(find.text('Post Listing for Free'), findsOneWidget);
    });

    testWidgets('calls onPostProperty when button tapped', (tester) async {
      var called = false;
      await tester.pumpWidget(_wrap(
        DashboardPostListingBanner(onPostProperty: () => called = true),
      ));
      await tester.tap(find.text('Post Listing for Free'));
      expect(called, isTrue);
    });

    testWidgets('shows reach 45k+ buyers text', (tester) async {
      await tester.pumpWidget(_wrap(
        DashboardPostListingBanner(onPostProperty: () {}),
      ));
      expect(find.textContaining('45k+'), findsOneWidget);
    });
  });

// ── DashboardInvestmentSection ────────────────────────────────────────────────

  group('DashboardInvestmentSection', () {
    testWidgets('shows Are you looking to invest? heading', (tester) async {
      await tester.pumpWidget(_wrap(
        DashboardInvestmentSection(onViewAll: () {}),
      ));
      expect(find.text('Are you looking to invest?'), findsOneWidget);
    });

    testWidgets('shows See all link', (tester) async {
      await tester.pumpWidget(_wrap(
        DashboardInvestmentSection(onViewAll: () {}),
      ));
      expect(find.text('See all'), findsOneWidget);
    });

    testWidgets('calls onViewAll when See all tapped', (tester) async {
      var called = false;
      await tester.pumpWidget(_wrap(
        DashboardInvestmentSection(onViewAll: () => called = true),
      ));
      await tester.tap(find.text('See all'));
      expect(called, isTrue);
    });

    testWidgets('shows Urban Brew Café investment card', (tester) async {
      await tester.pumpWidget(_wrap(
        DashboardInvestmentSection(onViewAll: () {}),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Urban Brew Café'), findsOneWidget);
    });

    testWidgets('shows VERIFIED and TRENDING and NEW tags', (tester) async {
      await tester.pumpWidget(_wrap(
        DashboardInvestmentSection(onViewAll: () {}),
      ));
      await tester.pumpAndSettle();
      expect(find.text('VERIFIED'), findsWidgets);

      // NEW and TRENDING cards may be off-screen in the horizontal ListView;
      // scroll right until both are rendered.
      final listView = find.byType(ListView);
      await tester.drag(listView, const Offset(-600, 0));
      await tester.pumpAndSettle();

      expect(find.text('NEW'), findsOneWidget);
      expect(find.text('TRENDING'), findsOneWidget);
    });

    testWidgets('shows Curated Opportunities subtitle', (tester) async {
      await tester.pumpWidget(_wrap(
        DashboardInvestmentSection(onViewAll: () {}),
      ));
      expect(find.textContaining('Curated Opportunities'), findsOneWidget);
    });
  });

// ── BLoC-driven integration: ProfileBloc + widgets ───────────────────────────

  group('ProfileBloc drives DashboardStatsStrip', () {
    testWidgets('shows visit count from ProfileBloc state', (tester) async {
      final bloc = _makeProfileBloc(profile: _profile());
      addTearDown(bloc.close);

      await tester.pumpWidget(
        BlocProvider<ProfileBloc>.value(
          value: bloc,
          child: MaterialApp(
            home: Scaffold(
              body: BlocBuilder<ProfileBloc, ProfileState>(
                builder: (ctx, state) => DashboardStatsStrip(
                  visitCount: state.visits.length,
                  completeness: 0,
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      expect(find.text('0'), findsOneWidget);
    });
  });

  group('HomeBloc drives DashboardFeaturedProperties', () {
    testWidgets('shows listings from HomeLoaded state', (tester) async {
      final listings = [
        _listing(id: 'bloc-feat-1'),
        _listing(id: 'bloc-feat-2')
      ];
      final homeBloc = _SeededHomeBloc(HomeLoaded(
        featuredListings: listings,
        recommendedListings: const [],
        listingFor: 'rent',
      ));
      addTearDown(homeBloc.close);

      await tester.pumpWidget(
        BlocProvider<HomeBloc>.value(
          value: homeBloc,
          child: MaterialApp(
            home: Scaffold(
              body: BlocBuilder<HomeBloc, HomeState>(
                builder: (ctx, state) {
                  final featured = state is HomeLoaded
                      ? state.featuredListings
                      : <ListingEntity>[];
                  return DashboardFeaturedProperties(
                    listings: featured,
                    isLoading: state is HomeLoading,
                    onTap: (_) {},
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Test Listing bloc-feat-1'), findsOneWidget);
      expect(find.text('Test Listing bloc-feat-2'), findsOneWidget);
    });

    testWidgets('shows loading state while HomeBloc is loading',
        (tester) async {
      final homeBloc = _SeededHomeBloc(const HomeLoading());
      addTearDown(homeBloc.close);

      await tester.pumpWidget(
        BlocProvider<HomeBloc>.value(
          value: homeBloc,
          child: MaterialApp(
            home: Scaffold(
              body: BlocBuilder<HomeBloc, HomeState>(
                builder: (ctx, state) => DashboardFeaturedProperties(
                  listings: state is HomeLoaded ? state.featuredListings : [],
                  isLoading: state is HomeLoading,
                  onTap: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(ListView), findsOneWidget);
    });
  });
} // end main
