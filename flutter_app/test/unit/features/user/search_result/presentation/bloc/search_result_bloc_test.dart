import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/user/home/domain/entities/listing_entity.dart';
import 'package:flutter_app/features/shared/filter/domain/entities/filter_entity.dart';
import 'package:flutter_app/features/user/search/domain/entities/search_query.dart';
import 'package:flutter_app/features/user/search/domain/entities/search_result_page.dart';
import 'package:flutter_app/features/user/search/domain/repositories/search_repository.dart';
import 'package:flutter_app/features/user/search/domain/usecases/search_listings.dart';
import 'package:flutter_app/features/user/search_result/presentation/bloc/search_result_bloc.dart';
import 'package:flutter_app/features/user/search_result/presentation/bloc/search_result_event.dart';
import 'package:flutter_app/features/user/search_result/presentation/bloc/search_result_state.dart';

class _FakeSearchListings implements SearchListingsUseCase {
  final Either<Failure, List<ListingEntity>> _listingsResult;
  _FakeSearchListings(this._listingsResult);

  @override
  Future<Either<Failure, SearchResultPage>> call(SearchQuery params) async =>
      _listingsResult.fold(
        (f) => Left(f),
        (listings) => Right(SearchResultPage(
          listings: listings,
          total: listings.length,
          page: params.page,
          pageSize: params.pageSize,
        )),
      );

  @override
  SearchRepository get repository => throw UnimplementedError();
}

ListingEntity _listing(String id, {double price = 10000}) => ListingEntity(
      id: id,
      title: 'Listing $id',
      locality: 'Area',
      city: 'City',
      price: price,
      type: 'apartment',
      listingFor: 'rent',
      imageUrl: '',
      isPremium: false,
      isBoosted: false,
      bedrooms: 2,
      areaSqft: 900,
    );

SearchResultBloc _buildBloc({
  Either<Failure, List<ListingEntity>>? result,
}) {
  return SearchResultBloc(
    searchListings:
        _FakeSearchListings(result ?? Right([_listing('1'), _listing('2')])),
  );
}

const _filter = FilterEntity(listingFor: 'rent');

void main() {
  group('SearchResultBloc', () {
    test('initial state is SearchResultInitial', () {
      final bloc = _buildBloc();
      expect(bloc.state, isA<SearchResultInitial>());
      bloc.close();
    });

    group('SearchResultLoad', () {
      blocTest<SearchResultBloc, SearchResultState>(
        'emits [loading, loaded] on success',
        build: _buildBloc,
        act: (b) =>
            b.add(const SearchResultLoad(query: 'apartment', filter: _filter)),
        expect: () => [
          isA<SearchResultLoading>(),
          predicate<SearchResultState>(
              (s) => s is SearchResultLoaded && s.listings.length == 2),
        ],
      );

      blocTest<SearchResultBloc, SearchResultState>(
        'emits [loading, error] on failure',
        build: () => _buildBloc(result: const Left(NetworkFailure())),
        act: (b) =>
            b.add(const SearchResultLoad(query: 'test', filter: _filter)),
        expect: () => [
          isA<SearchResultLoading>(),
          isA<SearchResultError>(),
        ],
      );

      blocTest<SearchResultBloc, SearchResultState>(
        'loaded state contains query and filter',
        build: _buildBloc,
        act: (b) =>
            b.add(const SearchResultLoad(query: 'villa', filter: _filter)),
        expect: () => [
          isA<SearchResultLoading>(),
          predicate<SearchResultState>((s) =>
              s is SearchResultLoaded &&
              s.query == 'villa' &&
              s.filter == _filter),
        ],
      );
    });

    group('SearchResultFilterChanged', () {
      blocTest<SearchResultBloc, SearchResultState>(
        'reloads with new filter when loaded',
        build: _buildBloc,
        act: (b) async {
          b.add(const SearchResultLoad(query: 'apt', filter: _filter));
          await Future.delayed(const Duration(milliseconds: 10));
          b.add(
              const SearchResultFilterChanged(FilterEntity(listingFor: 'buy')));
        },
        expect: () => [
          isA<SearchResultLoading>(),
          predicate<SearchResultState>((s) => s is SearchResultLoaded),
          isA<SearchResultLoading>(),
          predicate<SearchResultState>(
              (s) => s is SearchResultLoaded && s.filter.listingFor == 'buy'),
        ],
      );

      blocTest<SearchResultBloc, SearchResultState>(
        'does nothing if not in loaded state',
        build: _buildBloc,
        act: (b) => b.add(const SearchResultFilterChanged(_filter)),
        expect: () => [],
      );
    });

    group('SearchResultSortChanged', () {
      blocTest<SearchResultBloc, SearchResultState>(
        'updates sortBy in filter when loaded',
        build: _buildBloc,
        act: (b) async {
          b.add(const SearchResultLoad(query: 'apt', filter: _filter));
          await Future.delayed(const Duration(milliseconds: 10));
          b.add(const SearchResultSortChanged('price_asc'));
        },
        expect: () => [
          isA<SearchResultLoading>(),
          predicate<SearchResultState>((s) => s is SearchResultLoaded),
          predicate<SearchResultState>(
              (s) => s is SearchResultLoaded && s.filter.sortBy == 'price_asc'),
        ],
      );
    });

    group('sorted getter', () {
      test('sorts by price_asc correctly', () async {
        final bloc = SearchResultBloc(
          searchListings: _FakeSearchListings(Right([
            _listing('a', price: 30000),
            _listing('b', price: 10000),
            _listing('c', price: 20000),
          ])),
        );
        bloc.add(const SearchResultLoad(
          query: 'test',
          filter: FilterEntity(sortBy: 'price_asc'),
        ));
        await Future.delayed(const Duration(milliseconds: 50));
        final state = bloc.state;
        if (state is SearchResultLoaded) {
          final prices = state.sorted.map((l) => l.price).toList();
          expect(prices, [10000, 20000, 30000]);
        }
        await bloc.close();
      });
    });

    group('SearchResultToggleSaved', () {
      blocTest<SearchResultBloc, SearchResultState>(
        'adds listing to savedIds when not saved',
        build: _buildBloc,
        act: (b) async {
          b.add(const SearchResultLoad(query: 'q', filter: _filter));
          await Future.delayed(const Duration(milliseconds: 10));
          b.add(const SearchResultToggleSaved('1'));
        },
        expect: () => [
          isA<SearchResultLoading>(),
          predicate<SearchResultState>((s) => s is SearchResultLoaded),
          predicate<SearchResultState>(
              (s) => s is SearchResultLoaded && s.savedIds.contains('1')),
        ],
      );

      blocTest<SearchResultBloc, SearchResultState>(
        'removes listing from savedIds when already saved',
        build: _buildBloc,
        act: (b) async {
          b.add(const SearchResultLoad(query: 'q', filter: _filter));
          await Future.delayed(const Duration(milliseconds: 10));
          b.add(const SearchResultToggleSaved('1'));
          b.add(const SearchResultToggleSaved('1'));
        },
        verify: (b) {
          final state = b.state;
          if (state is SearchResultLoaded) {
            expect(state.savedIds.contains('1'), isFalse);
          }
        },
      );
    });
  });
}
