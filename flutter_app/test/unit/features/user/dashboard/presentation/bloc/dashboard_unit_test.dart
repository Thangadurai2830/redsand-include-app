// Unit tests for dashboard-related BLoCs and logic.
// Covers: HomeBloc, ProfileBloc, LoginBloc, price-formatting logic,
//         WebSocket events, and all remaining event handlers.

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

// ── Fakes ─────────────────────────────────────────────────────────────────────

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

class _FakeGetReputedSellers implements GetReputedSellers {
  Either<Failure, List<SellerEntity>> result;
  _FakeGetReputedSellers(this.result);
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<SellerEntity>>> call(NoParams p) async => result;
}

class _FakeGetBlogArticles implements GetBlogArticles {
  Either<Failure, List<BlogArticleEntity>> result;
  _FakeGetBlogArticles(this.result);
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<BlogArticleEntity>>> call(NoParams p) async =>
      result;
}

class _FakeGetInvestmentOpportunities implements GetInvestmentOpportunities {
  Either<Failure, List<InvestmentOpportunityEntity>> result;
  _FakeGetInvestmentOpportunities(this.result);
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
  final Either<Failure, void> result;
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
  final Either<Failure, void> result;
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

// ── Fixture helpers ───────────────────────────────────────────────────────────

ListingEntity _listing({
  String id = 'l-1',
  String listingFor = 'rent',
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
      listingFor: listingFor,
      imageUrl: 'https://example.com/img.png',
      isPremium: isPremium,
      isBoosted: isBoosted,
      bedrooms: 2,
      areaSqft: 950,
    );

UserProfile _profile({String name = 'Arjun Sharma'}) => UserProfile(
      fullName: name,
      email: 'test@redsand.in',
      phone: '9876543210',
      address: '123 Main St',
      avatarUrl: '',
    );

SiteVisitRecord _visit(String id, {String status = 'confirmed'}) =>
    SiteVisitRecord(
      id: id,
      propertyName: 'Property $id',
      propertyAddress: '123 Test St',
      visitDate: '2024-01-01',
      visitTime: '10:00',
      status: status,
      receiptUrl: null,
      notes: '',
    );

HomeBloc _makeHomeBloc({
  Either<Failure, List<ListingEntity>>? featured,
  Either<Failure, List<ListingEntity>>? recommended,
  Either<Failure, List<ListingEntity>>? search,
  Either<Failure, List<SearchSuggestionEntity>>? suggestions,
  Either<Failure, List<SellerEntity>>? sellers,
  Either<Failure, List<BlogArticleEntity>>? blogs,
  Either<Failure, List<InvestmentOpportunityEntity>>? investments,
}) =>
    HomeBloc(
      getFeaturedListings: _FakeFeatured(featured ?? Right([_listing()])),
      getRecommendedListings:
          _FakeRecommended(recommended ?? Right([_listing()])),
      searchListings: _FakeSearch(search ?? Right([_listing()])),
      getSearchSuggestions: _FakeSuggestions(suggestions ??
          const Right([
            SearchSuggestionEntity(
                id: 'sg-1', text: 'Indiranagar', type: 'locality')
          ])),
      getReputedSellers: _FakeGetReputedSellers(sellers ?? const Right([])),
      getBlogArticles: _FakeGetBlogArticles(blogs ?? const Right([])),
      getInvestmentOpportunities:
          _FakeGetInvestmentOpportunities(investments ?? const Right([])),
      locationService: _fakeLocationService,
    );

ProfileBloc _makeProfileBloc({
  Either<Failure, UserProfile>? profileResult,
  Either<Failure, List<SiteVisitRecord>>? visitsResult,
  Either<Failure, UserProfile>? updateResult,
  Either<Failure, void>? cancelResult,
  Either<Failure, SiteVisitRecord>? updateVisitResult,
  Either<Failure, void>? deleteResult,
}) =>
    ProfileBloc(
      getProfile: _FakeGetProfile(profileResult ?? Right(_profile())),
      updateProfile: _FakeUpdateProfile(updateResult ?? Right(_profile())),
      getSiteVisits: _FakeGetVisits(visitsResult ?? Right([_visit('v-1')])),
      cancelSiteVisit: _FakeCancelSiteVisit(cancelResult ?? const Right(null)),
      updateSiteVisitStatus: _FakeUpdateSiteVisitStatus(updateVisitResult),
      deleteAccount: _FakeDeleteAccount(deleteResult ?? const Right(null)),
    );

AuthToken _token({String access = 'tok'}) => AuthToken(
      accessToken: access,
      refreshToken: 'ref',
      role: UserRole.user,
      expiresAt: DateTime(2099),
    );

LoginBloc _makeLoginBloc({
  Either<Failure, AuthToken>? loginResult,
  Either<Failure, void>? logoutResult,
  Either<Failure, AuthToken>? googleResult,
}) =>
    LoginBloc(
      login: _FakeLogin(loginResult ?? Right(_token())),
      logout: _FakeLogout(logoutResult ?? const Right(null)),
      loginWithGoogle:
          _FakeLoginWithGoogle(googleResult ?? Right(_token(access: 'g-tok'))),
    );

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  // ── HomeBloc ────────────────────────────────────────────────────────────────

  group('HomeBloc — initial state', () {
    test('starts with HomeInitial', () {
      final bloc = _makeHomeBloc();
      expect(bloc.state, isA<HomeInitial>());
      bloc.close();
    });
  });

  group('HomeBloc — LoadHomeData', () {
    test('emits HomeLoading then HomeLoaded on success', () async {
      final featured = [_listing(id: 'f-1'), _listing(id: 'f-2')];
      final recommended = [_listing(id: 'r-1')];
      final bloc = _makeHomeBloc(
          featured: Right(featured), recommended: Right(recommended));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          isA<HomeLoading>(),
          predicate<HomeState>((s) =>
              s is HomeLoaded &&
              s.featuredListings.length == 2 &&
              s.recommendedListings.length == 1 &&
              s.listingFor == 'rent'),
        ]),
      );
      bloc.add(const LoadHomeData());
      await expectation;
      await bloc.close();
    });

    test('emits HomeError when featured listings fail', () async {
      final bloc = _makeHomeBloc(
        featured: const Left(NetworkFailure()),
        recommended: Right([_listing()]),
      );

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([isA<HomeLoading>(), isA<HomeError>()]),
      );
      bloc.add(const LoadHomeData());
      await expectation;
      await bloc.close();
    });

    test('emits HomeError when recommended listings fail', () async {
      final bloc = _makeHomeBloc(
        featured: Right([_listing()]),
        recommended: const Left(NetworkFailure()),
      );

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([isA<HomeLoading>(), isA<HomeError>()]),
      );
      bloc.add(const LoadHomeData());
      await expectation;
      await bloc.close();
    });

    test('loads listings for buy when listingFor is buy', () async {
      final buyListings = [_listing(id: 'b-1', listingFor: 'buy')];
      final bloc = _makeHomeBloc(
          featured: Right(buyListings), recommended: Right(buyListings));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          isA<HomeLoading>(),
          predicate<HomeState>((s) => s is HomeLoaded && s.listingFor == 'buy'),
        ]),
      );
      bloc.add(const LoadHomeData(listingFor: 'buy'));
      await expectation;
      await bloc.close();
    });

    test('loads pg listings correctly', () async {
      final pgListings = [_listing(id: 'pg-1', listingFor: 'pg')];
      final bloc = _makeHomeBloc(
          featured: Right(pgListings), recommended: Right(pgListings));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          isA<HomeLoading>(),
          predicate<HomeState>((s) => s is HomeLoaded && s.listingFor == 'pg'),
        ]),
      );
      bloc.add(const LoadHomeData(listingFor: 'pg'));
      await expectation;
      await bloc.close();
    });

    test('HomeLoaded contains correct listing counts', () async {
      final featured = List.generate(5, (i) => _listing(id: 'f-$i'));
      final recommended = List.generate(3, (i) => _listing(id: 'r-$i'));
      final bloc = _makeHomeBloc(
          featured: Right(featured), recommended: Right(recommended));

      final states = <HomeState>[];
      bloc.stream.listen(states.add);
      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final loaded = states.whereType<HomeLoaded>().first;
      expect(loaded.featuredListings, hasLength(5));
      expect(loaded.recommendedListings, hasLength(3));
      await bloc.close();
    });

    test('HomeLoaded includes sellers, blogs, and investments', () async {
      const sellers = [
        SellerEntity(
            id: 's-1',
            name: 'Seller One',
            role: 'agent',
            initials: 'SO',
            propertyCount: 10)
      ];
      const blogs = [
        BlogArticleEntity(
            id: 'b-1',
            title: 'Blog 1',
            category: 'Real Estate',
            dateLabel: 'Jan 2024',
            url: '')
      ];
      const investments = [
        InvestmentOpportunityEntity(
            id: 'i-1',
            name: 'Inv 1',
            growthLabel: '+12%',
            tag: 'Hot',
            location: 'Bangalore')
      ];
      final bloc = _makeHomeBloc(
        sellers: const Right(sellers),
        blogs: const Right(blogs),
        investments: const Right(investments),
      );

      final states = <HomeState>[];
      bloc.stream.listen(states.add);
      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final loaded = states.whereType<HomeLoaded>().first;
      expect(loaded.sellers, hasLength(1));
      expect(loaded.blogArticles, hasLength(1));
      expect(loaded.investments, hasLength(1));
      await bloc.close();
    });

    test('succeeds even when sellers/blogs/investments fail', () async {
      final bloc = _makeHomeBloc(
        sellers: const Left(NetworkFailure()),
        blogs: const Left(NetworkFailure()),
        investments: const Left(NetworkFailure()),
      );

      final states = <HomeState>[];
      bloc.stream.listen(states.add);
      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last, isA<HomeLoaded>());
      final loaded = states.last as HomeLoaded;
      expect(loaded.sellers, isEmpty);
      expect(loaded.blogArticles, isEmpty);
      expect(loaded.investments, isEmpty);
      await bloc.close();
    });
  });

  group('HomeBloc — ToggleListingFor', () {
    test('emits HomeRefreshing then HomeLoaded with new listingFor', () async {
      final bloc = _makeHomeBloc(
        featured: Right([_listing()]),
        recommended: Right([_listing()]),
      );

      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          isA<HomeRefreshing>(),
          predicate<HomeState>((s) => s is HomeLoaded && s.listingFor == 'buy'),
        ]),
      );
      bloc.add(const ToggleListingFor('buy'));
      await expectation;
      await bloc.close();
    });

    test('does nothing when current state is not HomeLoaded', () async {
      final bloc = _makeHomeBloc();
      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);

      bloc.add(const ToggleListingFor('buy'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states, isEmpty);
      await bloc.close();
    });

    test('HomeRefreshing carries stale listings while refreshing', () async {
      final initialFeatured = [_listing(id: 'old-f')];
      final initialRecommended = [_listing(id: 'old-r')];
      final bloc = _makeHomeBloc(
        featured: Right(initialFeatured),
        recommended: Right(initialRecommended),
      );

      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const ToggleListingFor('buy'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      final refreshing = states.whereType<HomeRefreshing>().first;
      expect(refreshing.featuredListings, same(initialFeatured));
      await bloc.close();
    });

    test('falls back to previous listings when featured reload fails',
        () async {
      final initial = [_listing(id: 'initial')];
      final bloc = HomeBloc(
        getFeaturedListings: _FakeFeatured(Right(initial)),
        getRecommendedListings: _FakeRecommended(Right(initial)),
        searchListings: _FakeSearch(Right(initial)),
        getSearchSuggestions: _FakeSuggestions(const Right([])),
        getReputedSellers: _FakeGetReputedSellers(const Right([])),
        getBlogArticles: _FakeGetBlogArticles(const Right([])),
        getInvestmentOpportunities:
            _FakeGetInvestmentOpportunities(const Right([])),
        locationService: _fakeLocationService,
      );

      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final failBloc = HomeBloc(
        getFeaturedListings: _FakeFeatured(const Left(NetworkFailure())),
        getRecommendedListings: _FakeRecommended(Right(initial)),
        searchListings: _FakeSearch(Right(initial)),
        getSearchSuggestions: _FakeSuggestions(const Right([])),
        getReputedSellers: _FakeGetReputedSellers(const Right([])),
        getBlogArticles: _FakeGetBlogArticles(const Right([])),
        getInvestmentOpportunities:
            _FakeGetInvestmentOpportunities(const Right([])),
        locationService: _fakeLocationService,
      );
      failBloc.emit(HomeLoaded(
        featuredListings: initial,
        recommendedListings: initial,
        listingFor: 'rent',
      ));

      final states = <HomeState>[];
      final sub = failBloc.stream.listen(states.add);
      failBloc.add(const ToggleListingFor('buy'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states.last, isA<HomeLoaded>());
      await bloc.close();
      await failBloc.close();
    });
  });

  group('HomeBloc — HomeRefreshRequested', () {
    test('re-loads data and emits HomeLoaded', () async {
      final bloc = _makeHomeBloc(
        featured: Right([_listing(id: 'fresh-f')]),
        recommended: Right([_listing(id: 'fresh-r')]),
      );

      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const HomeRefreshRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states.last, isA<HomeLoaded>());
      await bloc.close();
    });

    test('preserves current listingFor when refreshing', () async {
      final bloc = _makeHomeBloc(
        featured: Right([_listing(listingFor: 'buy')]),
        recommended: Right([_listing(listingFor: 'buy')]),
      );

      bloc.add(const LoadHomeData(listingFor: 'buy'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const HomeRefreshRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      final loaded = states.whereType<HomeLoaded>().last;
      expect(loaded.listingFor, 'buy');
      await bloc.close();
    });

    test('defaults to rent when state is not HomeLoaded', () async {
      final bloc = _makeHomeBloc();

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const HomeRefreshRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      final loaded = states.whereType<HomeLoaded>().last;
      expect(loaded.listingFor, 'rent');
      await bloc.close();
    });
  });

  group('HomeBloc — SearchQueryChanged', () {
    test('emits HomeSearchSuggestionsLoaded with results', () async {
      final suggestions = [
        const SearchSuggestionEntity(
            id: 's1', text: 'Koramangala', type: 'locality'),
        const SearchSuggestionEntity(
            id: 's2', text: 'Kodihalli', type: 'locality'),
      ];
      final bloc = _makeHomeBloc(suggestions: Right(suggestions));

      final expectation = expectLater(
        bloc.stream,
        emits(predicate<HomeState>((s) =>
            s is HomeSearchSuggestionsLoaded &&
            s.suggestions.length == 2 &&
            s.suggestions.first.text == 'Koramangala')),
      );
      bloc.add(const SearchQueryChanged('kor'));
      await expectation;
      await bloc.close();
    });

    test('triggers ClearSearch when query is empty', () async {
      final bloc = _makeHomeBloc(
        featured: Right([_listing()]),
        recommended: Right([_listing()]),
      );

      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final expectation =
          expectLater(bloc.stream, emitsThrough(isA<HomeLoaded>()));
      bloc.add(const SearchQueryChanged(''));
      await expectation;
      await bloc.close();
    });

    test('does not emit when suggestions fail', () async {
      final bloc = _makeHomeBloc(suggestions: const Left(NetworkFailure()));
      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);

      bloc.add(const SearchQueryChanged('fail'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states, isEmpty);
      await bloc.close();
    });
  });

  group('HomeBloc — SubmitSearch', () {
    test('emits HomeLoading then HomeSearchResultsLoaded on success', () async {
      final results = [_listing(id: 's-1'), _listing(id: 's-2')];
      final bloc = _makeHomeBloc(search: Right(results));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          isA<HomeLoading>(),
          predicate<HomeState>((s) =>
              s is HomeSearchResultsLoaded &&
              s.results.length == 2 &&
              s.query == 'apartment'),
        ]),
      );
      bloc.add(const SubmitSearch('apartment'));
      await expectation;
      await bloc.close();
    });

    test('emits HomeError when search fails', () async {
      final bloc = _makeHomeBloc(search: const Left(NetworkFailure()));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([isA<HomeLoading>(), isA<HomeError>()]),
      );
      bloc.add(const SubmitSearch('fail'));
      await expectation;
      await bloc.close();
    });

    test('uses listingFor from HomeLoaded state when submitting search',
        () async {
      final bloc = _makeHomeBloc(
        featured: Right([_listing(listingFor: 'buy')]),
        recommended: Right([_listing(listingFor: 'buy')]),
        search: Right([_listing(id: 'sr-1')]),
      );

      bloc.add(const LoadHomeData(listingFor: 'buy'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const SubmitSearch('villa'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states.last, isA<HomeSearchResultsLoaded>());
      await bloc.close();
    });

    test('uses default listingFor rent when state is not HomeLoaded', () async {
      final bloc = _makeHomeBloc(search: Right([_listing()]));

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const SubmitSearch('plot'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states.any((s) => s is HomeSearchResultsLoaded), isTrue);
      await bloc.close();
    });
  });

  group('HomeBloc — ClearSearch', () {
    test('reloads home data', () async {
      final bloc = _makeHomeBloc(
        featured: Right([_listing()]),
        recommended: Right([_listing()]),
      );

      final expectation =
          expectLater(bloc.stream, emitsThrough(isA<HomeLoaded>()));
      bloc.add(const ClearSearch());
      await expectation;
      await bloc.close();
    });
  });

  group('HomeBloc — HomeListingUpdatedSocket', () {
    test('patches matching listing price in featured and recommended',
        () async {
      final initial = [_listing(id: 'upd-1', price: 25000)];
      final bloc = _makeHomeBloc(
        featured: Right(initial),
        recommended: Right(initial),
      );

      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const HomeListingUpdatedSocket({'id': 'upd-1', 'price': 35000}));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      final loaded = states.whereType<HomeLoaded>().last;
      expect(loaded.featuredListings.first.price, 35000.0);
      expect(loaded.recommendedListings.first.price, 35000.0);
      await bloc.close();
    });

    test('ignores update when id is not in the list', () async {
      final initial = [_listing(id: 'a-1')];
      final bloc = _makeHomeBloc(
        featured: Right(initial),
        recommended: Right(initial),
      );

      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(
          const HomeListingUpdatedSocket({'id': 'unknown', 'price': 99999}));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states, isEmpty);
      await bloc.close();
    });

    test('ignores update when id field is missing', () async {
      final initial = [_listing(id: 'a-1')];
      final bloc = _makeHomeBloc(
        featured: Right(initial),
        recommended: Right(initial),
      );

      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const HomeListingUpdatedSocket({'price': 99999}));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states, isEmpty);
      await bloc.close();
    });

    test('does nothing when state is not HomeLoaded', () async {
      final bloc = _makeHomeBloc();
      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);

      bloc.add(const HomeListingUpdatedSocket({'id': 'any', 'price': 50000}));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states, isEmpty);
      await bloc.close();
    });

    test('patches title and isBoosted fields', () async {
      final initial = [_listing(id: 'patch-1')];
      final bloc = _makeHomeBloc(
        featured: Right(initial),
        recommended: Right(initial),
      );

      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const HomeListingUpdatedSocket(
          {'id': 'patch-1', 'title': 'Updated Title', 'isBoosted': true}));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      final loaded = states.whereType<HomeLoaded>().last;
      expect(loaded.featuredListings.first.title, 'Updated Title');
      expect(loaded.featuredListings.first.isBoosted, isTrue);
      await bloc.close();
    });
  });

  group('HomeBloc — HomeListingNewSocket', () {
    test('prepends new listing to featured list', () async {
      final existing = [_listing(id: 'existing')];
      final bloc = _makeHomeBloc(
        featured: Right(existing),
        recommended: Right(existing),
      );

      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const HomeListingNewSocket({
        'id': 'new-1',
        'title': 'New Listing',
        'price': 50000,
        'type': 'apartment',
      }));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      final loaded = states.whereType<HomeLoaded>().last;
      expect(loaded.featuredListings.first.id, 'new-1');
      expect(loaded.featuredListings, hasLength(2));
      await bloc.close();
    });

    test('does not add duplicate listing', () async {
      final existing = [_listing(id: 'dup-1')];
      final bloc = _makeHomeBloc(
        featured: Right(existing),
        recommended: Right(existing),
      );

      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const HomeListingNewSocket({
        'id': 'dup-1',
        'title': 'Duplicate',
        'price': 50000,
        'type': 'apartment',
      }));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states, isEmpty);
      await bloc.close();
    });

    test('ignores malformed data missing required id', () async {
      final existing = [_listing(id: 'safe')];
      final bloc = _makeHomeBloc(
        featured: Right(existing),
        recommended: Right(existing),
      );

      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const HomeListingNewSocket({'title': 'No ID', 'price': 50000}));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states, isEmpty);
      await bloc.close();
    });

    test('does nothing when state is not HomeLoaded', () async {
      final bloc = _makeHomeBloc();
      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);

      bloc.add(const HomeListingNewSocket(
          {'id': 'n-1', 'title': 'New', 'price': 50000, 'type': 'apartment'}));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states, isEmpty);
      await bloc.close();
    });
  });

  group('HomeLoaded.copyWith', () {
    test('creates copy with updated listingFor', () {
      const original = HomeLoaded(
        featuredListings: [],
        recommendedListings: [],
        listingFor: 'rent',
      );
      final updated = original.copyWith(listingFor: 'buy');
      expect(updated.listingFor, 'buy');
      expect(updated.featuredListings, same(original.featuredListings));
    });

    test('preserves all optional fields when not overridden', () {
      const sellers = [
        SellerEntity(
            id: 's-1',
            name: 'Seller',
            role: 'agent',
            initials: 'S',
            propertyCount: 5)
      ];
      const original = HomeLoaded(
        featuredListings: [],
        recommendedListings: [],
        listingFor: 'rent',
        sellers: sellers,
      );
      final copy = original.copyWith(listingFor: 'buy');
      expect(copy.sellers, same(sellers));
    });
  });

  // ── ProfileBloc ─────────────────────────────────────────────────────────────

  group('ProfileBloc — initial state', () {
    test('starts with ProfileStatus.initial', () {
      final bloc = _makeProfileBloc();
      expect(bloc.state.status, ProfileStatus.initial);
      expect(bloc.state.profile, isNull);
      expect(bloc.state.visits, isEmpty);
      bloc.close();
    });
  });

  group('ProfileBloc — ProfileLoadRequested', () {
    test('emits loading then loaded on success', () async {
      final profile = _profile(name: 'Priya Nair');
      final visits = [_visit('v1'), _visit('v2')];
      final bloc = _makeProfileBloc(
        profileResult: Right(profile),
        visitsResult: Right(visits),
      );

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.first.status, ProfileStatus.loading);
      expect(states.last.status, ProfileStatus.loaded);
      expect(states.last.profile?.fullName, 'Priya Nair');
      expect(states.last.visits, hasLength(2));
      await bloc.close();
    });

    test('emits failure when getProfile fails', () async {
      final bloc =
          _makeProfileBloc(profileResult: const Left(NetworkFailure()));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.status, ProfileStatus.failure);
      expect(states.last.message, isNotNull);
      await bloc.close();
    });

    test('loads profile with empty visits when getVisits fails', () async {
      final bloc = _makeProfileBloc(
        profileResult: Right(_profile()),
        visitsResult: const Left(NetworkFailure()),
      );

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.status, ProfileStatus.loaded);
      expect(states.last.visits, isEmpty);
      await bloc.close();
    });

    test('clears message on load', () async {
      final bloc = _makeProfileBloc(profileResult: Right(_profile()));
      bloc.emit(const ProfileState.initial().copyWith(message: 'old message'));

      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bloc.state.message, isNull);
      await bloc.close();
    });
  });

  group('ProfileBloc — ProfileRefreshRequested', () {
    test('emits loaded with successMessage after refresh', () async {
      final bloc = _makeProfileBloc(
        profileResult: Right(_profile()),
        visitsResult: Right([_visit('v1')]),
      );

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

    test('sets loading status when profile is null', () async {
      final bloc = _makeProfileBloc(profileResult: Right(_profile()));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileRefreshRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.first.status, ProfileStatus.loading);
      await bloc.close();
    });
  });

  group('ProfileBloc — ProfileUpdateRequested', () {
    test('emits loaded with updated profile on success', () async {
      final updated = _profile(name: 'Updated Name');
      final bloc = _makeProfileBloc(updateResult: Right(updated));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileUpdateRequested(
        ProfileUpdateRequest(
          fullName: 'Updated Name',
          phone: '9000000000',
          address: 'New Address',
        ),
      ));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.status, ProfileStatus.loaded);
      expect(states.last.profile?.fullName, 'Updated Name');
      expect(states.last.message, 'Profile updated successfully');
      await bloc.close();
    });

    test('emits failure when update fails', () async {
      final bloc = _makeProfileBloc(updateResult: const Left(NetworkFailure()));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileUpdateRequested(
        ProfileUpdateRequest(
          fullName: 'Fail Name',
          phone: '9000000000',
          address: 'Some Address',
        ),
      ));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.status, ProfileStatus.failure);
      await bloc.close();
    });

    test('sets isSavingProfile true while saving', () async {
      final bloc = _makeProfileBloc(updateResult: Right(_profile()));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileUpdateRequested(
        ProfileUpdateRequest(
          fullName: 'Test',
          phone: '9000000000',
          address: 'Addr',
        ),
      ));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.first.isSavingProfile, isTrue);
      expect(states.last.isSavingProfile, isFalse);
      await bloc.close();
    });
  });

  group('ProfileBloc — VisitHistoryRefreshRequested', () {
    test('refreshes visit history', () async {
      final visits = [_visit('a'), _visit('b'), _visit('c')];
      final bloc = _makeProfileBloc(visitsResult: Right(visits));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const VisitHistoryRefreshRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.visits, hasLength(3));
      expect(states.last.message, 'Visit history refreshed');
      await bloc.close();
    });

    test('emits failure when visits refresh fails', () async {
      final bloc = _makeProfileBloc(visitsResult: const Left(NetworkFailure()));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const VisitHistoryRefreshRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.status, ProfileStatus.failure);
      await bloc.close();
    });

    test('sets isLoadingVisits true while loading', () async {
      final bloc = _makeProfileBloc(visitsResult: Right([_visit('v1')]));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const VisitHistoryRefreshRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.first.isLoadingVisits, isTrue);
      expect(states.last.isLoadingVisits, isFalse);
      await bloc.close();
    });
  });

  group('ProfileBloc — ProfileMessageCleared', () {
    test('clears message from state', () async {
      final bloc = _makeProfileBloc(profileResult: Right(_profile()));
      bloc.emit(const ProfileState.initial().copyWith(message: 'some message'));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileMessageCleared());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.message, isNull);
      await bloc.close();
    });

    test('preserves other state fields when clearing message', () async {
      final profile = _profile(name: 'Test User');
      final bloc = _makeProfileBloc(profileResult: Right(profile));
      bloc.emit(ProfileState(
        status: ProfileStatus.loaded,
        profile: profile,
        visits: [_visit('v1')],
        isSavingProfile: false,
        isLoadingVisits: false,
        isDeletingAccount: false,
        message: 'some message',
      ));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileMessageCleared());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.status, ProfileStatus.loaded);
      expect(states.last.profile?.fullName, 'Test User');
      expect(states.last.visits, hasLength(1));
      expect(states.last.message, isNull);
      await bloc.close();
    });
  });

  group('ProfileBloc — CancelSiteVisitRequested', () {
    test('removes visit from list on success', () async {
      final visits = [_visit('v1'), _visit('v2'), _visit('v3')];
      final bloc = _makeProfileBloc(
        profileResult: Right(_profile()),
        visitsResult: Right(visits),
        cancelResult: const Right(null),
      );

      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const CancelSiteVisitRequested('v2'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.visits, hasLength(2));
      expect(states.last.visits.any((v) => v.id == 'v2'), isFalse);
      expect(states.last.message, 'Visit cancelled successfully');
      await bloc.close();
    });

    test('emits failure when cancel fails', () async {
      final bloc = _makeProfileBloc(
        profileResult: Right(_profile()),
        visitsResult: Right([_visit('v1')]),
        cancelResult: const Left(NetworkFailure()),
      );

      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const CancelSiteVisitRequested('v1'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.status, ProfileStatus.failure);
      expect(states.last.message, isNotNull);
      await bloc.close();
    });
  });

  group('ProfileBloc — UpdateSiteVisitStatusRequested', () {
    test('updates matching visit in list on success', () async {
      final original = _visit('upd-1', status: 'confirmed');
      final updated = SiteVisitRecord(
        id: 'upd-1',
        propertyName: original.propertyName,
        propertyAddress: original.propertyAddress,
        visitDate: original.visitDate,
        visitTime: original.visitTime,
        status: 'completed',
        receiptUrl: null,
        notes: '',
      );
      final bloc = _makeProfileBloc(
        profileResult: Right(_profile()),
        visitsResult: Right([original]),
        updateVisitResult: Right(updated),
      );

      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const UpdateSiteVisitStatusRequested(
          visitId: 'upd-1', status: 'completed'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.visits.first.status, 'completed');
      expect(states.last.message, 'Visit updated successfully');
      await bloc.close();
    });

    test('emits failure when update status fails', () async {
      final bloc = _makeProfileBloc(
        profileResult: Right(_profile()),
        visitsResult: Right([_visit('v1')]),
        updateVisitResult: const Left(NetworkFailure()),
      );

      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const UpdateSiteVisitStatusRequested(
          visitId: 'v1', status: 'cancelled'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.status, ProfileStatus.failure);
      await bloc.close();
    });
  });

  group('ProfileBloc — DeleteAccountRequested', () {
    test('sets isDeletingAccount then resets to initial on success', () async {
      final bloc = _makeProfileBloc(
        profileResult: Right(_profile()),
        deleteResult: const Right(null),
      );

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

    test('emits failure message when delete fails', () async {
      final bloc = _makeProfileBloc(
        profileResult: Right(_profile()),
        deleteResult: const Left(NetworkFailure()),
      );

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const DeleteAccountRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.isDeletingAccount, isFalse);
      expect(states.last.message, isNotNull);
      await bloc.close();
    });
  });

  group('ProfileBloc — ProfileUpdatedSocket', () {
    test('patches profile fields from socket data', () async {
      final bloc = _makeProfileBloc(profileResult: Right(_profile()));
      bloc.emit(ProfileState(
        status: ProfileStatus.loaded,
        profile: _profile(name: 'Old Name'),
        visits: const [],
        isSavingProfile: false,
        isLoadingVisits: false,
        isDeletingAccount: false,
        message: null,
      ));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileUpdatedSocket({'fullName': 'Socket Name'}));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.profile?.fullName, 'Socket Name');
      expect(states.last.message, 'Profile updated');
      await bloc.close();
    });

    test('uses existing values for fields absent in socket data', () async {
      final original = _profile(name: 'Keep Name');
      final bloc = _makeProfileBloc(profileResult: Right(original));
      bloc.emit(ProfileState(
        status: ProfileStatus.loaded,
        profile: original,
        visits: const [],
        isSavingProfile: false,
        isLoadingVisits: false,
        isDeletingAccount: false,
        message: null,
      ));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileUpdatedSocket({'phone': '9999999999'}));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.profile?.fullName, 'Keep Name');
      expect(states.last.profile?.phone, '9999999999');
      await bloc.close();
    });

    test('works when current profile is null', () async {
      final bloc = _makeProfileBloc(profileResult: Right(_profile()));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileUpdatedSocket({'fullName': 'New User'}));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.profile?.fullName, 'New User');
      await bloc.close();
    });
  });

  group('ProfileBloc — ProfileSiteVisitUpdatedSocket', () {
    test('updates existing visit from socket data', () async {
      final visit = _visit('sv-1', status: 'confirmed');
      final bloc = _makeProfileBloc(
        profileResult: Right(_profile()),
        visitsResult: Right([visit]),
      );

      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileSiteVisitUpdatedSocket({
        'id': 'sv-1',
        'status': 'completed',
        'propertyName': 'Updated Property',
        'propertyAddress': '456 New St',
        'visitDate': '2024-02-01',
        'visitTime': '11:00',
      }));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final updated = states.last.visits.firstWhere((v) => v.id == 'sv-1');
      expect(updated.status, 'completed');
      expect(updated.propertyName, 'Updated Property');
      await bloc.close();
    });

    test('prepends new visit when id not found in existing list', () async {
      final bloc = _makeProfileBloc(
        profileResult: Right(_profile()),
        visitsResult: Right([_visit('sv-existing')]),
      );

      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileSiteVisitUpdatedSocket({
        'id': 'sv-new',
        'status': 'pending',
        'propertyName': 'Brand New',
        'propertyAddress': '789 New St',
        'visitDate': '2024-03-01',
        'visitTime': '14:00',
      }));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last.visits, hasLength(2));
      expect(states.last.visits.first.id, 'sv-new');
      await bloc.close();
    });

    test('ignores socket data with no id', () async {
      final bloc = _makeProfileBloc(
        profileResult: Right(_profile()),
        visitsResult: Right([_visit('sv-1')]),
      );

      bloc.add(const ProfileLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final states = <ProfileState>[];
      bloc.stream.listen(states.add);
      bloc.add(const ProfileSiteVisitUpdatedSocket({'status': 'completed'}));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states, isEmpty);
      await bloc.close();
    });
  });

  group('ProfileState.copyWith', () {
    test('preserves unchanged fields', () {
      final profile = _profile();
      final state = ProfileState(
        status: ProfileStatus.loaded,
        profile: profile,
        visits: const [],
        isSavingProfile: false,
        isLoadingVisits: false,
        isDeletingAccount: false,
        message: null,
      );
      final updated = state.copyWith(isSavingProfile: true);

      expect(updated.profile, same(profile));
      expect(updated.isSavingProfile, isTrue);
      expect(updated.status, ProfileStatus.loaded);
    });

    test('clearMessage sets message to null', () {
      final state = const ProfileState.initial().copyWith(message: 'test');
      final cleared = state.copyWith(clearMessage: true);
      expect(cleared.message, isNull);
    });

    test('message is not overwritten when clearMessage is false', () {
      final state = const ProfileState.initial().copyWith(message: 'keep me');
      final copy = state.copyWith(status: ProfileStatus.loaded);
      expect(copy.message, 'keep me');
    });
  });

  // ── UserProfile entity ───────────────────────────────────────────────────────

  group('UserProfile entity', () {
    test('firstName extraction from fullName', () {
      final profile = _profile(name: 'Arjun Kumar Sharma');
      expect(profile.fullName.split(' ').first, 'Arjun');
    });

    test('single name profile — firstName is the full name', () {
      final profile = _profile(name: 'Priya');
      expect(profile.fullName.split(' ').first, 'Priya');
    });

    test('empty fullName falls back to "there" greeting', () {
      final profile = _profile(name: '');
      final rawName = profile.fullName.trim();
      final firstName = rawName.isNotEmpty ? rawName.split(' ').first : 'there';
      expect(firstName, 'there');
    });

    test('equality — two profiles with same data are equal', () {
      final a = _profile(name: 'Test');
      final b = _profile(name: 'Test');
      expect(a, equals(b));
    });

    test('equality — profiles with different names are not equal', () {
      final a = _profile(name: 'Alice');
      final b = _profile(name: 'Bob');
      expect(a, isNot(equals(b)));
    });
  });

  // ── ListingEntity ─────────────────────────────────────────────────────────────

  group('ListingEntity', () {
    test('isPremium and isBoosted default to false', () {
      final listing = _listing();
      expect(listing.isPremium, isFalse);
      expect(listing.isBoosted, isFalse);
    });

    test('isPremium and isBoosted can be set to true', () {
      final listing = _listing(isPremium: true, isBoosted: true);
      expect(listing.isPremium, isTrue);
      expect(listing.isBoosted, isTrue);
    });

    test('equality — two listings with same id are equal', () {
      final a = _listing(id: 'same');
      final b = _listing(id: 'same');
      expect(a, equals(b));
    });

    test('equality — listings with different ids are not equal', () {
      final a = _listing(id: 'l-1');
      final b = _listing(id: 'l-2');
      expect(a, isNot(equals(b)));
    });

    test('price field stores double correctly', () {
      final listing = _listing(price: 1234567.89);
      expect(listing.price, closeTo(1234567.89, 0.01));
    });
  });

  // ── Price formatting (mirrors _formatPrice in widgets) ────────────────────────

  group('Price formatting logic', () {
    String formatPrice(double price) {
      if (price >= 10000000) {
        return '₹${(price / 10000000).toStringAsFixed(2)} Cr';
      }
      if (price >= 100000) return '₹${(price / 100000).toStringAsFixed(1)} L';
      return '₹${price.toStringAsFixed(0)}';
    }

    test('formats price below 1 lakh as raw', () {
      expect(formatPrice(25000), '₹25000');
    });

    test('formats price in lakhs', () {
      expect(formatPrice(500000), '₹5.0 L');
      expect(formatPrice(2500000), '₹25.0 L');
    });

    test('formats price in crores', () {
      expect(formatPrice(10000000), '₹1.00 Cr');
      expect(formatPrice(50000000), '₹5.00 Cr');
    });

    test('formats price at exactly 1 lakh boundary', () {
      expect(formatPrice(100000), '₹1.0 L');
    });

    test('formats price at exactly 1 crore boundary', () {
      expect(formatPrice(10000000), '₹1.00 Cr');
    });

    test('formats small price (monthly rent range)', () {
      expect(formatPrice(8500), '₹8500');
    });

    test('formats fractional lakh price', () {
      expect(formatPrice(150000), '₹1.5 L');
    });

    test('formats large crore price', () {
      expect(formatPrice(100000000), '₹10.00 Cr');
    });

    test('zero price formats as raw zero', () {
      expect(formatPrice(0), '₹0');
    });
  });

  // ── LoginBloc (email/password login) ─────────────────────────────────────────

  group('LoginBloc — LoginSubmitted', () {
    test('emits LoginLoading then LoginSuccess on valid credentials', () async {
      final bloc = _makeLoginBloc(loginResult: Right(_token()));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([isA<LoginLoading>(), isA<LoginSuccess>()]),
      );
      bloc.add(
          const LoginSubmitted(email: 'user@redsand.in', password: 'pass123'));
      await expectation;
      await bloc.close();
    });

    test('emits LoginFailure on invalid credentials', () async {
      final bloc = _makeLoginBloc(loginResult: const Left(NetworkFailure()));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([isA<LoginLoading>(), isA<LoginFailure>()]),
      );
      bloc.add(const LoginSubmitted(email: 'bad@test.com', password: 'wrong'));
      await expectation;
      await bloc.close();
    });

    test('LoginSuccess carries correct role', () async {
      final bloc = _makeLoginBloc(
          loginResult: Right(AuthToken(
        accessToken: 'tok',
        refreshToken: 'ref',
        role: UserRole.user,
        expiresAt: DateTime(2099),
      )));

      final states = <LoginState>[];
      bloc.stream.listen(states.add);
      bloc.add(
          const LoginSubmitted(email: 'user@redsand.in', password: 'pass123'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final success = states.whereType<LoginSuccess>().first;
      expect(success.role, UserRole.user);
      await bloc.close();
    });

    test('LoginFailure carries non-empty message', () async {
      final bloc = _makeLoginBloc(loginResult: const Left(NetworkFailure()));

      final states = <LoginState>[];
      bloc.stream.listen(states.add);
      bloc.add(const LoginSubmitted(email: 'fail@test.com', password: 'bad'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final failure = states.whereType<LoginFailure>().first;
      expect(failure.message, isNotEmpty);
      await bloc.close();
    });

    test('uses password loading source', () async {
      final bloc = _makeLoginBloc(loginResult: Right(_token()));

      final states = <LoginState>[];
      bloc.stream.listen(states.add);
      bloc.add(const LoginSubmitted(email: 'u@r.in', password: 'p'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final loading = states.whereType<LoginLoading>().first;
      expect(loading.source, LoginLoadingSource.password);
      await bloc.close();
    });
  });

  // ── LoginBloc (dashboard logout path) ────────────────────────────────────────

  group('LoginBloc — LogoutRequested', () {
    test('emits LogoutSuccess on successful logout', () async {
      final bloc = _makeLoginBloc(logoutResult: const Right(null));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([isA<LoginLoading>(), isA<LogoutSuccess>()]),
      );
      bloc.add(const LogoutRequested());
      await expectation;
      await bloc.close();
    });

    test('emits LogoutFailure when logout fails', () async {
      final bloc = _makeLoginBloc(logoutResult: const Left(NetworkFailure()));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([isA<LoginLoading>(), isA<LogoutFailure>()]),
      );
      bloc.add(const LogoutRequested());
      await expectation;
      await bloc.close();
    });

    test('LogoutFailure carries message', () async {
      final bloc = _makeLoginBloc(logoutResult: const Left(NetworkFailure()));

      final states = <LoginState>[];
      bloc.stream.listen(states.add);
      bloc.add(const LogoutRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final failure = states.whereType<LogoutFailure>().first;
      expect(failure.message, isNotEmpty);
      await bloc.close();
    });

    test('uses logout loading source', () async {
      final bloc = _makeLoginBloc(logoutResult: const Right(null));

      final states = <LoginState>[];
      bloc.stream.listen(states.add);
      bloc.add(const LogoutRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final loading = states.whereType<LoginLoading>().first;
      expect(loading.source, LoginLoadingSource.logout);
      await bloc.close();
    });
  });

  group('LoginBloc — Google login', () {
    test('emits LoginSuccess on successful Google login', () async {
      final bloc = _makeLoginBloc(
        googleResult: Right(_token(access: 'g')),
      );

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([isA<LoginLoading>(), isA<LoginSuccess>()]),
      );
      bloc.add(const LoginWithGoogleRequested(idToken: 'google-id'));
      await expectation;
      await bloc.close();
    });

    test('emits LoginFailure when Google login fails', () async {
      final bloc = _makeLoginBloc(googleResult: const Left(NetworkFailure()));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([isA<LoginLoading>(), isA<LoginFailure>()]),
      );
      bloc.add(const LoginWithGoogleRequested(idToken: 'bad-id'));
      await expectation;
      await bloc.close();
    });

    test('uses google loading source', () async {
      final bloc = _makeLoginBloc(googleResult: Right(_token(access: 'g')));

      final states = <LoginState>[];
      bloc.stream.listen(states.add);
      bloc.add(const LoginWithGoogleRequested(idToken: 'gid'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final loading = states.whereType<LoginLoading>().first;
      expect(loading.source, LoginLoadingSource.google);
      await bloc.close();
    });

    test('LoginFailure message is non-empty on Google failure', () async {
      final bloc = _makeLoginBloc(googleResult: const Left(NetworkFailure()));

      final states = <LoginState>[];
      bloc.stream.listen(states.add);
      bloc.add(const LoginWithGoogleRequested(idToken: 'bad'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final failure = states.whereType<LoginFailure>().first;
      expect(failure.message, isNotEmpty);
      await bloc.close();
    });
  });
}
