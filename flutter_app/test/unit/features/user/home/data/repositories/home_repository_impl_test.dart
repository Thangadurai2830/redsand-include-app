import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/user/home/data/datasources/home_remote_data_source.dart';
import 'package:flutter_app/features/user/home/data/models/home_model.dart';
import 'package:flutter_app/features/user/home/data/repositories/home_repository_impl.dart';
import 'package:flutter_app/features/user/home/domain/entities/search_params.dart';

// ── Fakes ─────────────────────────────────────────────────────────────────────

class FakeHomeRemoteDataSource implements HomeRemoteDataSource {
  List<ListingModel>? featuredResult;
  List<ListingModel>? recommendedResult;
  List<ListingModel>? searchResult;
  List<SearchSuggestionModel>? suggestionsResult;
  bool throwOnFeatured = false;
  bool throwOnRecommended = false;
  bool throwOnSearch = false;
  bool throwOnSuggestions = false;

  @override
  Future<List<ListingModel>> getFeaturedListings(String listingFor) async {
    if (throwOnFeatured) throw Exception('network error');
    return featuredResult ?? [];
  }

  @override
  Future<List<ListingModel>> getRecommendedListings(String listingFor) async {
    if (throwOnRecommended) throw Exception('network error');
    return recommendedResult ?? [];
  }

  @override
  Future<List<ListingModel>> searchListings(SearchParams params) async {
    if (throwOnSearch) throw Exception('network error');
    return searchResult ?? [];
  }

  @override
  Future<List<SearchSuggestionModel>> getSearchSuggestions(String query) async {
    if (throwOnSuggestions) throw Exception('network error');
    return suggestionsResult ?? [];
  }

  @override
  Future<List<SellerModel>> getReputedSellers() async => [];

  @override
  Future<List<BlogArticleModel>> getBlogArticles() async => [];

  @override
  Future<List<InvestmentOpportunityModel>> getInvestmentOpportunities() async =>
      [];
}

// ── Helpers ───────────────────────────────────────────────────────────────────

ListingModel _listing({String id = 'l-1', String listingFor = 'rent'}) =>
    ListingModel(
      id: id,
      title: 'Test Listing',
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

SearchSuggestionModel _suggestion(String text) =>
    SearchSuggestionModel(id: text, text: text, type: 'locality');

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  late FakeHomeRemoteDataSource remote;
  late HomeRepositoryImpl repo;

  setUp(() {
    remote = FakeHomeRemoteDataSource();
    repo = HomeRepositoryImpl(remoteDataSource: remote);
  });

  group('getFeaturedListings', () {
    test('returns remote listings on success', () async {
      remote.featuredResult = [_listing(id: 'l-1'), _listing(id: 'l-2')];

      final result = await repo.getFeaturedListings('rent');

      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected Right'), (listings) {
        expect(listings, hasLength(2));
        expect(listings.first.id, 'l-1');
      });
    });

    test('returns ParseFailure when remote throws', () async {
      remote.throwOnFeatured = true;

      final result = await repo.getFeaturedListings('rent');

      expect(result.isLeft(), isTrue);
      result.fold(
        (f) => expect(f, isA<ParseFailure>()),
        (_) => fail('expected Left'),
      );
    });
  });

  group('getRecommendedListings', () {
    test('returns remote listings on success', () async {
      remote.recommendedResult = [_listing(id: 'rec-1')];

      final result = await repo.getRecommendedListings('rent');

      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected Right'), (listings) {
        expect(listings.first.id, 'rec-1');
      });
    });

    test('returns failure when remote throws', () async {
      remote.throwOnRecommended = true;

      final result = await repo.getRecommendedListings('rent');
      expect(result.isLeft(), isTrue);
    });
  });

  group('searchListings', () {
    const params = SearchParams(query: 'studio', listingFor: 'rent');

    test('returns remote search results on success', () async {
      remote.searchResult = [_listing(id: 'search-1')];

      final result = await repo.searchListings(params);

      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected Right'), (listings) {
        expect(listings.first.id, 'search-1');
      });
    });

    test('returns failure when remote throws', () async {
      remote.throwOnSearch = true;

      final result = await repo.searchListings(params);
      expect(result.isLeft(), isTrue);
    });
  });

  group('getSearchSuggestions', () {
    test('returns remote suggestions on success', () async {
      remote.suggestionsResult = [_suggestion('Koramangala')];

      final result = await repo.getSearchSuggestions('kor');

      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected Right'), (suggs) {
        expect(suggs.first.text, 'Koramangala');
      });
    });

    test('returns Right([]) when remote throws (graceful degradation)',
        () async {
      remote.throwOnSuggestions = true;

      final result = await repo.getSearchSuggestions('xyz');

      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected Right'), (suggs) {
        expect(suggs, isEmpty);
      });
    });
  });

  group('ListingEntity equality', () {
    test('two identical listings are equal', () {
      final a = _listing(id: 'l-1');
      final b = _listing(id: 'l-1');
      expect(a, equals(b));
    });

    test('listings with different ids are not equal', () {
      final a = _listing(id: 'l-1');
      final b = _listing(id: 'l-2');
      expect(a, isNot(equals(b)));
    });
  });
}
