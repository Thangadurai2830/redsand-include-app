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
import 'package:flutter_app/core/services/location_service.dart';

final _fakeLocationService = LocationService();

// ── Fakes ─────────────────────────────────────────────────────────────────────

class FakeGetFeaturedListings implements GetFeaturedListings {
  Either<Failure, List<ListingEntity>> result;
  FakeGetFeaturedListings(this.result);

  @override
  HomeRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, List<ListingEntity>>> call(
          ListingParams params) async =>
      result;
}

class FakeGetRecommendedListings implements GetRecommendedListings {
  Either<Failure, List<ListingEntity>> result;
  FakeGetRecommendedListings(this.result);

  @override
  HomeRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, List<ListingEntity>>> call(
          ListingParams params) async =>
      result;
}

class FakeSearchListings implements SearchListings {
  Either<Failure, List<ListingEntity>> result;
  FakeSearchListings(this.result);

  @override
  HomeRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, List<ListingEntity>>> call(
          SearchParams params) async =>
      result;
}

class FakeGetSearchSuggestions implements GetSearchSuggestions {
  Either<Failure, List<SearchSuggestionEntity>> result;
  FakeGetSearchSuggestions(this.result);

  @override
  HomeRepository get repository => throw UnimplementedError();

  @override
  Future<Either<Failure, List<SearchSuggestionEntity>>> call(
          SuggestionParams params) async =>
      result;
}

class _FakeGetReputedSellers implements GetReputedSellers {
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<SellerEntity>>> call(NoParams p) async =>
      const Right([]);
}

class _FakeGetBlogArticles implements GetBlogArticles {
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<BlogArticleEntity>>> call(NoParams p) async =>
      const Right([]);
}

class _FakeGetInvestmentOpportunities implements GetInvestmentOpportunities {
  @override
  HomeRepository get repository => throw UnimplementedError();
  @override
  Future<Either<Failure, List<InvestmentOpportunityEntity>>> call(
          NoParams p) async =>
      const Right([]);
}

// ── Helpers ───────────────────────────────────────────────────────────────────

ListingEntity _listing({String id = 'l-1', String listingFor = 'rent'}) =>
    ListingEntity(
      id: id,
      title: 'Test Listing $id',
      locality: 'Indiranagar',
      city: 'Bangalore',
      price: 25000,
      type: 'apartment',
      listingFor: listingFor,
      imageUrl: 'https://example.com/img.png',
      isPremium: false,
      isBoosted: false,
      bedrooms: 2,
      areaSqft: 950,
    );

SearchSuggestionEntity _suggestion(String text) =>
    SearchSuggestionEntity(id: text, text: text, type: 'locality');

HomeBloc _makeBloc({
  Either<Failure, List<ListingEntity>>? featuredResult,
  Either<Failure, List<ListingEntity>>? recommendedResult,
  Either<Failure, List<ListingEntity>>? searchResult,
  Either<Failure, List<SearchSuggestionEntity>>? suggestionsResult,
}) {
  return HomeBloc(
    getFeaturedListings:
        FakeGetFeaturedListings(featuredResult ?? Right([_listing()])),
    getRecommendedListings:
        FakeGetRecommendedListings(recommendedResult ?? Right([_listing()])),
    searchListings: FakeSearchListings(searchResult ?? Right([_listing()])),
    getSearchSuggestions: FakeGetSearchSuggestions(
        suggestionsResult ?? Right([_suggestion('Indiranagar')])),
    getReputedSellers: _FakeGetReputedSellers(),
    getBlogArticles: _FakeGetBlogArticles(),
    getInvestmentOpportunities: _FakeGetInvestmentOpportunities(),
    locationService: _fakeLocationService,
  );
}

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  group('HomeBloc initial state', () {
    test('starts with HomeInitial', () {
      final bloc = _makeBloc();
      expect(bloc.state, isA<HomeInitial>());
      bloc.close();
    });
  });

  group('LoadHomeData', () {
    test('emits HomeLoading then HomeLoaded on success', () async {
      final featured = [_listing(id: 'f-1'), _listing(id: 'f-2')];
      final recommended = [_listing(id: 'r-1')];
      final bloc = _makeBloc(
        featuredResult: Right(featured),
        recommendedResult: Right(recommended),
      );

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
      final bloc = _makeBloc(
        featuredResult: const Left(NetworkFailure()),
        recommendedResult: Right([_listing()]),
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
      final bloc = _makeBloc(
        featuredResult: Right([_listing()]),
        recommendedResult: const Left(NetworkFailure()),
      );

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([isA<HomeLoading>(), isA<HomeError>()]),
      );

      bloc.add(const LoadHomeData());
      await expectation;
      await bloc.close();
    });

    test('loads buy listings when listingFor is buy', () async {
      final buyListings = [_listing(id: 'buy-1', listingFor: 'buy')];
      final bloc = _makeBloc(
        featuredResult: Right(buyListings),
        recommendedResult: Right(buyListings),
      );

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
  });

  group('ToggleListingFor', () {
    test('reloads listings with new listingFor when state is HomeLoaded',
        () async {
      final bloc = _makeBloc(
        featuredResult: Right([_listing()]),
        recommendedResult: Right([_listing()]),
      );

      // Load initial data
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
      final bloc = _makeBloc();
      // State is HomeInitial — toggle should not trigger a reload

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);

      bloc.add(const ToggleListingFor('buy'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states, isEmpty);
      await bloc.close();
    });
  });

  group('SearchQueryChanged', () {
    test('emits HomeSearchSuggestionsLoaded with results', () async {
      final suggestions = [
        _suggestion('Koramangala'),
        _suggestion('Kodihalli')
      ];
      final bloc = _makeBloc(suggestionsResult: Right(suggestions));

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
      final bloc = _makeBloc(
        featuredResult: Right([_listing()]),
        recommendedResult: Right([_listing()]),
      );

      // Start with loaded state
      bloc.add(const LoadHomeData());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final expectation = expectLater(
        bloc.stream,
        emitsThrough(isA<HomeLoaded>()),
      );

      bloc.add(const SearchQueryChanged(''));
      await expectation;
      await bloc.close();
    });

    test('does not emit when suggestions fail', () async {
      final bloc = _makeBloc(
        suggestionsResult: const Left(NetworkFailure()),
      );

      final states = <HomeState>[];
      final sub = bloc.stream.listen(states.add);

      bloc.add(const SearchQueryChanged('fail'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(states, isEmpty);
      await bloc.close();
    });
  });

  group('SubmitSearch', () {
    test('emits HomeLoading then HomeSearchResultsLoaded on success', () async {
      final results = [_listing(id: 's-1'), _listing(id: 's-2')];
      final bloc = _makeBloc(searchResult: Right(results));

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
      final bloc = _makeBloc(searchResult: const Left(NetworkFailure()));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([isA<HomeLoading>(), isA<HomeError>()]),
      );

      bloc.add(const SubmitSearch('fails'));
      await expectation;
      await bloc.close();
    });

    test('uses listingFor from current HomeLoaded state', () async {
      final bloc = _makeBloc(
        featuredResult: Right([_listing(listingFor: 'buy')]),
        recommendedResult: Right([_listing(listingFor: 'buy')]),
        searchResult: Right([_listing()]),
      );

      // Load buy listings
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
  });

  group('ClearSearch', () {
    test('reloads home data', () async {
      final bloc = _makeBloc(
        featuredResult: Right([_listing()]),
        recommendedResult: Right([_listing()]),
      );

      final expectation = expectLater(
        bloc.stream,
        emitsThrough(isA<HomeLoaded>()),
      );

      bloc.add(const ClearSearch());
      await expectation;
      await bloc.close();
    });
  });

  group('HomeLoaded.copyWith', () {
    test('creates copy with updated fields', () {
      final original = HomeLoaded(
        featuredListings: [_listing(id: 'f-1')],
        recommendedListings: [_listing(id: 'r-1')],
        listingFor: 'rent',
      );
      final updated = original.copyWith(listingFor: 'buy');

      expect(updated.listingFor, 'buy');
      expect(updated.featuredListings, same(original.featuredListings));
    });
  });
}
