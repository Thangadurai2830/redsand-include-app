// Integration tests for the user dashboard flow.
// Simulates real user scenarios: loading dashboard, toggling listing type,
// searching, profile management, site visit operations, WebSocket live updates,
// and auth (login / logout).

import 'package:dartz/dartz.dart';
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
import 'package:flutter_app/features/user/home/presentation/bloc/home_event.dart';
import 'package:flutter_app/features/user/home/presentation/bloc/home_state.dart';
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
import 'package:flutter_app/features/shared/profile/presentation/bloc/profile_event.dart';
import 'package:flutter_app/features/shared/profile/presentation/bloc/profile_state.dart';
import 'package:flutter_app/features/shared/auth/domain/usecases/logout.dart';
import 'package:flutter_app/features/shared/auth/domain/usecases/login.dart';
import 'package:flutter_app/features/shared/auth/domain/usecases/login_with_google.dart';
import 'package:flutter_app/features/shared/auth/domain/entities/auth_token.dart';
import 'package:flutter_app/features/shared/auth/domain/entities/user_role.dart';
import 'package:flutter_app/features/shared/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_app/features/shared/auth/presentation/bloc/login_bloc.dart';
import 'package:flutter_app/core/services/location_service.dart';

final _fakeLocationService = LocationService();

// ── Configurable fakes ────────────────────────────────────────────────────────
// Each fake holds a mutable `result` so tests can swap behaviour mid-scenario.

class _FakeFeatured implements GetFeaturedListings {
  Either<Failure, List<ListingEntity>> result;
  _FakeFeatured(this.result);
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<ListingEntity>>> call(ListingParams p) async =>
      result;
}

class _FakeRecommended implements GetRecommendedListings {
  Either<Failure, List<ListingEntity>> result;
  _FakeRecommended(this.result);
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<ListingEntity>>> call(ListingParams p) async =>
      result;
}

class _FakeSearch implements SearchListings {
  Either<Failure, List<ListingEntity>> result;
  _FakeSearch(this.result);
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<ListingEntity>>> call(SearchParams p) async =>
      result;
}

class _FakeSuggestions implements GetSearchSuggestions {
  Either<Failure, List<SearchSuggestionEntity>> result;
  _FakeSuggestions(this.result);
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<SearchSuggestionEntity>>> call(
          SuggestionParams p) async =>
      result;
}

class _FakeSellers implements GetReputedSellers {
  Either<Failure, List<SellerEntity>> result;
  _FakeSellers(this.result);
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<SellerEntity>>> call(NoParams p) async => result;
}

class _FakeBlogs implements GetBlogArticles {
  Either<Failure, List<BlogArticleEntity>> result;
  _FakeBlogs(this.result);
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<BlogArticleEntity>>> call(NoParams p) async =>
      result;
}

class _FakeInvestments implements GetInvestmentOpportunities {
  Either<Failure, List<InvestmentOpportunityEntity>> result;
  _FakeInvestments(this.result);
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<InvestmentOpportunityEntity>>> call(
          NoParams p) async =>
      result;
}

class _FakeGetProfile implements GetProfile {
  Either<Failure, UserProfile> result;
  _FakeGetProfile(this.result);
  @override
  ProfileRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, UserProfile>> call(NoParams p) async => result;
}

class _FakeUpdateProfile implements UpdateProfile {
  Either<Failure, UserProfile> result;
  _FakeUpdateProfile(this.result);
  @override
  ProfileRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, UserProfile>> call(ProfileUpdateRequest p) async =>
      result;
}

class _FakeGetVisits implements GetSiteVisits {
  Either<Failure, List<SiteVisitRecord>> result;
  _FakeGetVisits(this.result);
  @override
  ProfileRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<SiteVisitRecord>>> call(NoParams p) async =>
      result;
}

class _FakeCancelSiteVisit implements CancelSiteVisit {
  Either<Failure, void> result;
  _FakeCancelSiteVisit([this.result = const Right(null)]);
  @override
  ProfileRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, void>> call(String visitId) async => result;
}

class _FakeUpdateSiteVisitStatus implements UpdateSiteVisitStatus {
  final Either<Failure, SiteVisitRecord>? _result;
  _FakeUpdateSiteVisitStatus([this._result]);
  @override
  ProfileRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, SiteVisitRecord>> call(
          String visitId, String status) async =>
      _result ?? const Left(NetworkFailure());
}

class _FakeDeleteAccount implements DeleteAccount {
  Either<Failure, void> result;
  _FakeDeleteAccount([this.result = const Right(null)]);
  @override
  ProfileRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, void>> call() async => result;
}

class _FakeLogin implements Login {
  Either<Failure, AuthToken> result;
  _FakeLogin(this.result);
  @override
  AuthRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, AuthToken>> call(LoginParams p) async => result;
}

class _FakeLogout implements Logout {
  Either<Failure, void> result;
  _FakeLogout(this.result);
  @override
  AuthRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, void>> call(NoParams p) async => result;
}

class _FakeLoginWithGoogle implements LoginWithGoogle {
  Either<Failure, AuthToken> result;
  _FakeLoginWithGoogle(this.result);
  @override
  AuthRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, AuthToken>> call(String idToken) async => result;
}

// ── Shared fixtures ───────────────────────────────────────────────────────────

const _kRentListings = [
  ListingEntity(
    id: 'rent-1',
    title: '2BHK Apartment',
    locality: 'Indiranagar',
    city: 'Bangalore',
    price: 25000,
    type: 'apartment',
    listingFor: 'rent',
    imageUrl: 'https://example.com/img.png',
    isPremium: false,
    isBoosted: false,
    bedrooms: 2,
    areaSqft: 950,
  ),
  ListingEntity(
    id: 'rent-2',
    title: '3BHK Villa',
    locality: 'Koramangala',
    city: 'Bangalore',
    price: 45000,
    type: 'villa',
    listingFor: 'rent',
    imageUrl: 'https://example.com/img2.png',
    isPremium: true,
    isBoosted: false,
    bedrooms: 3,
    areaSqft: 1500,
  ),
];

const _kBuyListings = [
  ListingEntity(
    id: 'buy-1',
    title: 'Studio Flat',
    locality: 'Whitefield',
    city: 'Bangalore',
    price: 4500000,
    type: 'apartment',
    listingFor: 'buy',
    imageUrl: 'https://example.com/buy.png',
    isPremium: false,
    isBoosted: true,
    bedrooms: 1,
    areaSqft: 450,
  ),
];

const _kProfile = UserProfile(
  fullName: 'Arjun Sharma',
  email: 'arjun@redsand.in',
  phone: '9876543210',
  address: '12, MG Road, Bangalore',
  avatarUrl: '',
);

SiteVisitRecord _visit(String id, {String status = 'confirmed'}) =>
    SiteVisitRecord(
      id: id,
      propertyName: 'Property $id',
      propertyAddress: '456 Test Ave',
      visitDate: '2024-06-15',
      visitTime: '10:00',
      status: status,
      receiptUrl: null,
      notes: 'Looking forward to the visit',
    );

AuthToken _token({UserRole role = UserRole.user}) => AuthToken(
      accessToken: 'access-tok',
      refreshToken: 'refresh-tok',
      role: role,
      expiresAt: DateTime(2099),
    );

// ── BLoC factories ────────────────────────────────────────────────────────────

HomeBloc _homeBloc({
  List<ListingEntity>? featured,
  List<ListingEntity>? recommended,
}) =>
    HomeBloc(
      getFeaturedListings:
          _FakeFeatured(Right(featured ?? _kRentListings)),
      getRecommendedListings:
          _FakeRecommended(Right(recommended ?? _kRentListings)),
      searchListings: _FakeSearch(const Right(_kRentListings)),
      getSearchSuggestions: _FakeSuggestions(const Right([
        SearchSuggestionEntity(
            id: 'sg-1', text: 'Indiranagar', type: 'locality'),
        SearchSuggestionEntity(
            id: 'sg-2', text: 'Koramangala', type: 'locality'),
      ])),
      getReputedSellers: _FakeSellers(const Right([])),
      getBlogArticles: _FakeBlogs(const Right([])),
      getInvestmentOpportunities: _FakeInvestments(const Right([])),
      locationService: _fakeLocationService,
    );

ProfileBloc _profileBloc({
  UserProfile? profile,
  List<SiteVisitRecord>? visits,
  Either<Failure, UserProfile>? updateResult,
  Either<Failure, void>? cancelResult,
  Either<Failure, SiteVisitRecord>? updateVisitResult,
  Either<Failure, void>? deleteResult,
}) =>
    ProfileBloc(
      getProfile: _FakeGetProfile(Right(profile ?? _kProfile)),
      updateProfile:
          _FakeUpdateProfile(updateResult ?? Right(profile ?? _kProfile)),
      getSiteVisits:
          _FakeGetVisits(Right(visits ?? [_visit('v-1'), _visit('v-2')])),
      cancelSiteVisit:
          _FakeCancelSiteVisit(cancelResult ?? const Right(null)),
      updateSiteVisitStatus: _FakeUpdateSiteVisitStatus(updateVisitResult),
      deleteAccount: _FakeDeleteAccount(deleteResult ?? const Right(null)),
    );

LoginBloc _loginBloc({
  Either<Failure, AuthToken>? loginResult,
  Either<Failure, void>? logoutResult,
  Either<Failure, AuthToken>? googleResult,
}) =>
    LoginBloc(
      login: _FakeLogin(loginResult ?? Right(_token())),
      logout: _FakeLogout(logoutResult ?? const Right(null)),
      loginWithGoogle: _FakeLoginWithGoogle(googleResult ?? Right(_token())),
    );

// ── Integration tests ─────────────────────────────────────────────────────────

void main() {
  // ── Scenario 1: Full dashboard load ─────────────────────────────────────────
  group('Scenario 1 — Dashboard loads rent listings on first open', () {
    test('HomeBloc transitions Initial → Loading → Loaded with rent data',
        () async {
      final bloc = _homeBloc();
      final states = <HomeState>[];
      bloc.stream.listen(states.add);

      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(states[0], isA<HomeLoading>());
      final loaded = states[1] as HomeLoaded;
      expect(loaded.listingFor, 'rent');
      expect(loaded.featuredListings, hasLength(2));
      expect(loaded.featuredListings.first.id, 'rent-1');
      await bloc.close();
    });

    test('loaded state has correct premium listing flag', () async {
      final bloc = _homeBloc();
      final states = <HomeState>[];
      bloc.stream.listen(states.add);

      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 100));

      final loaded = states.last as HomeLoaded;
      final premium = loaded.featuredListings.where((l) => l.isPremium);
      expect(premium, hasLength(1));
      expect(premium.first.id, 'rent-2');
      await bloc.close();
    });
  });

  // ── Scenario 2: Toggle listing type rent → buy ───────────────────────────────
  group('Scenario 2 — User toggles from Rent to Buy', () {
    test('shows stale listings during refresh then replaces with buy data',
        () async {
      final buyFake = _FakeFeatured(const Right(_kBuyListings));
      final bloc = HomeBloc(
        getFeaturedListings: buyFake,
        getRecommendedListings: _FakeRecommended(const Right(_kRentListings)),
        searchListings: _FakeSearch(const Right([])),
        getSearchSuggestions: _FakeSuggestions(const Right([])),
        getReputedSellers: _FakeSellers(const Right([])),
        getBlogArticles: _FakeBlogs(const Right([])),
        getInvestmentOpportunities: _FakeInvestments(const Right([])),
        locationService: _fakeLocationService,
      );

      // Phase 1: initial rent load using rent listings
      buyFake.result = const Right(_kRentListings);
      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect((bloc.state as HomeLoaded).listingFor, 'rent');

      // Phase 2: toggle — now swap fake to return buy listings
      buyFake.result = const Right(_kBuyListings);
      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const ToggleListingFor('buy'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await sub.cancel();

      final refreshing = states.whereType<HomeRefreshing>().toList();
      expect(refreshing, isNotEmpty,
          reason: 'HomeRefreshing must be emitted while fetching');
      expect(refreshing.first.listingFor, 'buy');

      final final_ = states.last as HomeLoaded;
      expect(final_.listingFor, 'buy');
      expect(final_.featuredListings.first.id, 'buy-1');
      await bloc.close();
    });
  });

  // ── Scenario 3: Search flow ───────────────────────────────────────────────
  group('Scenario 3 — User searches for a property', () {
    test('typing shows autocomplete suggestions', () async {
      final bloc = _homeBloc();
      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const SearchQueryChanged('indir'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      final sugg = states.whereType<HomeSearchSuggestionsLoaded>().first;
      expect(sugg.suggestions.any((s) => s.text.contains('Indiranagar')),
          isTrue);
      await bloc.close();
    });

    test('submitting query shows results then clearing reloads dashboard',
        () async {
      final searchFake = _FakeSearch(const Right(_kRentListings));
      final bloc = HomeBloc(
        getFeaturedListings: _FakeFeatured(const Right(_kRentListings)),
        getRecommendedListings: _FakeRecommended(const Right(_kRentListings)),
        searchListings: searchFake,
        getSearchSuggestions: _FakeSuggestions(const Right([])),
        getReputedSellers: _FakeSellers(const Right([])),
        getBlogArticles: _FakeBlogs(const Right([])),
        getInvestmentOpportunities: _FakeInvestments(const Right([])),
        locationService: _fakeLocationService,
      );

      // Step 1: load dashboard
      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // Step 2: submit search
      final searchStates = <HomeState>[];
      final sub = bloc.stream.listen(searchStates.add);
      bloc.add(const SubmitSearch('2BHK'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(searchStates.any((s) => s is HomeSearchResultsLoaded), isTrue);
      final results = searchStates.whereType<HomeSearchResultsLoaded>().first;
      expect(results.query, '2BHK');
      expect(results.results, hasLength(2));

      // Step 3: clear search — should reload to HomeLoaded
      bloc.add(const ClearSearch());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(bloc.state, isA<HomeLoaded>());
      await bloc.close();
    });

    test('empty query clears search without hitting search API', () async {
      final bloc = _homeBloc();
      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      bloc.add(const SearchQueryChanged(''));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bloc.state, isA<HomeLoaded>());
      await bloc.close();
    });
  });

  // ── Scenario 4: Profile load and update ──────────────────────────────────────
  group('Scenario 4 — User views and updates profile', () {
    test('loads profile and visits on open', () async {
      final visits = [_visit('v1'), _visit('v2'), _visit('v3')];
      final bloc = _profileBloc(
        profile: _kProfile,
        visits: visits,
      );

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(states.first.status, ProfileStatus.loading);
      final loaded = states.last;
      expect(loaded.status, ProfileStatus.loaded);
      expect(loaded.profile?.fullName, 'Arjun Sharma');
      expect(loaded.visits, hasLength(3));
      await bloc.close();
    });

    test('updates profile name and shows success message', () async {
      final updatedProfile = UserProfile(
        fullName: 'Arjun Kumar',
        email: _kProfile.email,
        phone: _kProfile.phone,
        address: _kProfile.address,
        avatarUrl: _kProfile.avatarUrl,
      );
      final bloc = _profileBloc(updateResult: Right(updatedProfile));

      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileUpdateRequested(
        ProfileUpdateRequest(
          fullName: 'Arjun Kumar',
          phone: '9876543210',
          address: '12, MG Road, Bangalore',
        ),
      ));
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(states.last.profile?.fullName, 'Arjun Kumar');
      expect(states.last.message, 'Profile updated successfully');
      expect(states.last.isSavingProfile, isFalse);
      await bloc.close();
    });

    test('refreshing profile shows stale data while loading', () async {
      final bloc = _profileBloc(profile: _kProfile);

      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileRefreshRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.status, ProfileStatus.loaded);
      expect(states.last.message, 'Profile refreshed');
      await bloc.close();
    });
  });

  // ── Scenario 5: Site visit management ────────────────────────────────────────
  group('Scenario 5 — User manages site visits', () {
    test('cancels a visit and it is removed from the list', () async {
      final visits = [_visit('v1'), _visit('v2'), _visit('v3')];
      final bloc = _profileBloc(visits: visits);

      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.visits, hasLength(3));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const CancelSiteVisitRequested('v2'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.visits, hasLength(2));
      expect(states.last.visits.any((v) => v.id == 'v2'), isFalse);
      expect(states.last.message, 'Visit cancelled successfully');
      await bloc.close();
    });

    test('updates visit status and confirms change in list', () async {
      final original = _visit('upd-v', status: 'confirmed');
      final updated = SiteVisitRecord(
        id: 'upd-v',
        propertyName: original.propertyName,
        propertyAddress: original.propertyAddress,
        visitDate: original.visitDate,
        visitTime: original.visitTime,
        status: 'completed',
        receiptUrl: 'https://receipts.example.com/r1.pdf',
        notes: original.notes,
      );
      final bloc = _profileBloc(
        visits: [original],
        updateVisitResult: Right(updated),
      );

      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const UpdateSiteVisitStatusRequested(
          visitId: 'upd-v', status: 'completed'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final changed = states.last.visits.firstWhere((v) => v.id == 'upd-v');
      expect(changed.status, 'completed');
      expect(changed.receiptUrl, isNotNull);
      await bloc.close();
    });

    test('refreshes visit list and shows count', () async {
      final visits = List.generate(5, (i) => _visit('rv-$i'));
      final bloc = _profileBloc(visits: visits);

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const VisitHistoryRefreshRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.visits, hasLength(5));
      expect(states.last.message, 'Visit history refreshed');
      await bloc.close();
    });
  });

  // ── Scenario 6: WebSocket live updates ───────────────────────────────────────
  group('Scenario 6 — Live WebSocket updates on the dashboard', () {
    test('listing price is updated in real-time via socket', () async {
      final bloc = _homeBloc(featured: _kRentListings);
      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const HomeListingUpdatedSocket({'id': 'rent-1', 'price': 30000}));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      final updated = (states.last as HomeLoaded)
          .featuredListings
          .firstWhere((l) => l.id == 'rent-1');
      expect(updated.price, 30000.0);
      await bloc.close();
    });

    test('new listing is prepended to featured when received via socket',
        () async {
      final bloc = _homeBloc(featured: _kRentListings);
      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const HomeListingNewSocket({
        'id': 'new-live',
        'title': 'Brand New Studio',
        'price': 15000,
        'type': 'apartment',
        'locality': 'HSR Layout',
        'city': 'Bangalore',
        'listingFor': 'rent',
        'imageUrl': '',
        'isPremium': false,
        'isBoosted': false,
        'bedrooms': 1,
        'areaSqft': 350,
      }));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      final loaded = states.last as HomeLoaded;
      expect(loaded.featuredListings.first.id, 'new-live');
      expect(loaded.featuredListings, hasLength(3));
      await bloc.close();
    });

    test('profile is patched in real-time via socket', () async {
      final bloc = _profileBloc(profile: _kProfile);
      bloc.emit(const ProfileState(
        status: ProfileStatus.loaded,
        profile: _kProfile,
        visits: [],
        isSavingProfile: false,
        isLoadingVisits: false,
        isDeletingAccount: false,
        message: null,
      ));

      final states = <ProfileState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const ProfileUpdatedSocket({
        'fullName': 'Arjun Sharma Updated',
        'phone': '9000000001',
      }));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states.last.profile?.fullName, 'Arjun Sharma Updated');
      expect(states.last.profile?.phone, '9000000001');
      expect(states.last.profile?.email, _kProfile.email);
      await bloc.close();
    });

    test('site visit is updated in real-time via socket', () async {
      final visit = _visit('sv-live', status: 'confirmed');
      final bloc = _profileBloc(visits: [visit]);

      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(ProfileSiteVisitUpdatedSocket({
        'id': 'sv-live',
        'status': 'completed',
        'propertyName': visit.propertyName,
        'propertyAddress': visit.propertyAddress,
        'visitDate': visit.visitDate,
        'visitTime': visit.visitTime,
      }));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      final updated =
          states.last.visits.firstWhere((v) => v.id == 'sv-live');
      expect(updated.status, 'completed');
      await bloc.close();
    });

    test('new visit is prepended when received via socket', () async {
      final bloc = _profileBloc(visits: [_visit('existing')]);
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const ProfileSiteVisitUpdatedSocket({
        'id': 'socket-new',
        'status': 'pending',
        'propertyName': 'New Property',
        'propertyAddress': '789 Socket St',
        'visitDate': '2024-07-01',
        'visitTime': '09:00',
      }));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states.last.visits, hasLength(2));
      expect(states.last.visits.first.id, 'socket-new');
      await bloc.close();
    });
  });

  // ── Scenario 7: Delete account flow ──────────────────────────────────────────
  group('Scenario 7 — User deletes account', () {
    test('sets isDeletingAccount flag then resets state to initial on success',
        () async {
      final bloc = _profileBloc(
        profile: _kProfile,
        deleteResult: const Right(null),
      );

      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.profile?.fullName, 'Arjun Sharma');

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const DeleteAccountRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.first.isDeletingAccount, isTrue);
      expect(states.last.isDeletingAccount, isFalse);
      expect(states.last.status, ProfileStatus.initial);
      expect(states.last.message, 'Account deleted');
      await bloc.close();
    });

    test('keeps account when deletion fails and shows error message', () async {
      final bloc = _profileBloc(
        profile: _kProfile,
        deleteResult: const Left(NetworkFailure()),
      );

      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const DeleteAccountRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.isDeletingAccount, isFalse);
      expect(states.last.message, isNotNull);
      expect(states.last.status, isNot(ProfileStatus.initial));
      await bloc.close();
    });
  });

  // ── Scenario 8: Auth — login and logout ──────────────────────────────────────
  group('Scenario 8 — Login and logout lifecycle', () {
    test('user logs in with email and reaches LoginSuccess', () async {
      final bloc = _loginBloc(loginResult: Right(_token()));
      final states = <LoginState>[];
      bloc.stream.listen(states.add);

      bloc.add(const LoginSubmitted(
          email: 'arjun@redsand.in', password: 'securepass'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.first, isA<LoginLoading>());
      expect(states.last, isA<LoginSuccess>());
      await bloc.close();
    });

    test('login failure shows non-empty message', () async {
      final bloc = _loginBloc(loginResult: const Left(NetworkFailure()));
      final states = <LoginState>[];
      bloc.stream.listen(states.add);

      bloc.add(const LoginSubmitted(email: 'bad@user.com', password: 'wrong'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final failure = states.whereType<LoginFailure>().first;
      expect(failure.message, isNotEmpty);
      await bloc.close();
    });

    test('user logs in with Google and reaches LoginSuccess', () async {
      final bloc =
          _loginBloc(googleResult: Right(_token(role: UserRole.user)));
      final states = <LoginState>[];
      bloc.stream.listen(states.add);

      bloc.add(const LoginWithGoogleRequested(idToken: 'google-jwt-token'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last, isA<LoginSuccess>());
      final success = states.last as LoginSuccess;
      expect(success.role, UserRole.user);
      await bloc.close();
    });

    test('user logs out from dashboard and reaches LogoutSuccess', () async {
      final bloc = _loginBloc(logoutResult: const Right(null));
      final states = <LoginState>[];
      bloc.stream.listen(states.add);

      bloc.add(const LogoutRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last, isA<LogoutSuccess>());
      await bloc.close();
    });

    test('logout failure shows error and stays logged in', () async {
      final bloc = _loginBloc(logoutResult: const Left(NetworkFailure()));
      final states = <LoginState>[];
      bloc.stream.listen(states.add);

      bloc.add(const LogoutRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final failure = states.whereType<LogoutFailure>().first;
      expect(failure.message, isNotEmpty);
      await bloc.close();
    });
  });

  // ── Scenario 9: Message lifecycle ────────────────────────────────────────────
  group('Scenario 9 — Toast/message lifecycle in ProfileBloc', () {
    test('message is cleared after ProfileMessageCleared event', () async {
      final bloc = _profileBloc(profile: _kProfile);
      bloc.emit(const ProfileState.initial()
          .copyWith(message: 'Profile updated successfully'));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileMessageCleared());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.message, isNull);
      await bloc.close();
    });

    test('message is set and then cleared in sequence', () async {
      final updated = UserProfile(
        fullName: 'Cleared Name',
        email: _kProfile.email,
        phone: _kProfile.phone,
        address: _kProfile.address,
        avatarUrl: _kProfile.avatarUrl,
      );
      final bloc = _profileBloc(updateResult: Right(updated));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);

      // Step 1: update
      bloc.add(const ProfileUpdateRequested(
        ProfileUpdateRequest(
          fullName: 'Cleared Name',
          phone: '9876543210',
          address: '12, MG Road',
        ),
      ));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(states.last.message, 'Profile updated successfully');

      // Step 2: clear
      bloc.add(const ProfileMessageCleared());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(states.last.message, isNull);
      await bloc.close();
    });
  });

  // ── Scenario 10: Refresh after network error ──────────────────────────────────
  group('Scenario 10 — Recovery from network error', () {
    test('dashboard reload succeeds after previous failure', () async {
      final featFake = _FakeFeatured(const Left(NetworkFailure()));
      final bloc = HomeBloc(
        getFeaturedListings: featFake,
        getRecommendedListings:
            _FakeRecommended(const Right(_kRentListings)),
        searchListings: _FakeSearch(const Right([])),
        getSearchSuggestions: _FakeSuggestions(const Right([])),
        getReputedSellers: _FakeSellers(const Right([])),
        getBlogArticles: _FakeBlogs(const Right([])),
        getInvestmentOpportunities: _FakeInvestments(const Right([])),
        locationService: _fakeLocationService,
      );

      // First load — fails
      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state, isA<HomeError>());

      // Recovery — now succeeds
      featFake.result = const Right(_kRentListings);
      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const HomeRefreshRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states.last, isA<HomeLoaded>());
      await bloc.close();
    });

    test('profile reload recovers after initial failure', () async {
      final profileFake =
          _FakeGetProfile(const Left(NetworkFailure()));
      final bloc = ProfileBloc(
        getProfile: profileFake,
        updateProfile: _FakeUpdateProfile(const Right(_kProfile)),
        getSiteVisits: _FakeGetVisits(Right([_visit('v1')])),
        cancelSiteVisit: _FakeCancelSiteVisit(),
        updateSiteVisitStatus: _FakeUpdateSiteVisitStatus(),
        deleteAccount: _FakeDeleteAccount(),
      );

      // First load — fails
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.status, ProfileStatus.failure);

      // Recovery — now succeeds
      profileFake.result = const Right(_kProfile);
      final states = <ProfileState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const ProfileRefreshRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states.last.status, ProfileStatus.loaded);
      expect(states.last.profile?.fullName, 'Arjun Sharma');
      await bloc.close();
    });
  });
}
