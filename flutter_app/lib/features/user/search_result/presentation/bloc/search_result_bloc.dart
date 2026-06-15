import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../home/domain/entities/listing_entity.dart';
import '../../../search/domain/entities/search_query.dart';
import '../../../search/domain/usecases/search_listings.dart';
import 'search_result_event.dart';
import 'search_result_state.dart';

class SearchResultBloc extends Bloc<SearchResultEvent, SearchResultState> {
  final SearchListingsUseCase searchListings;

  static const int _pageSize = 20;

  SearchResultBloc({required this.searchListings})
      : super(const SearchResultInitial()) {
    on<SearchResultLoad>(_onLoad);
    on<SearchResultLoadMore>(_onLoadMore);
    on<SearchResultFilterChanged>(_onFilterChanged);
    on<SearchResultSortChanged>(_onSortChanged);
    on<SearchResultToggleSaved>(_onToggleSaved);
    on<SearchResultListingUpdatedSocket>(_onListingUpdatedSocket);
  }

  Future<void> _onLoad(
      SearchResultLoad event, Emitter<SearchResultState> emit) async {
    emit(const SearchResultLoading());
    final result = await searchListings(
      SearchQuery(
        query: event.query,
        filter: event.filter,
        page: 1,
        pageSize: _pageSize,
      ),
    );
    result.fold(
      (_) => emit(const SearchResultError('Failed to load results')),
      (page) => emit(SearchResultLoaded(
        listings: page.listings,
        query: event.query,
        filter: event.filter,
        total: page.total,
        currentPage: 1,
      )),
    );
  }

  Future<void> _onLoadMore(
      SearchResultLoadMore event, Emitter<SearchResultState> emit) async {
    final current = state;
    if (current is! SearchResultLoaded || !current.hasMore ||
        current.isLoadingMore) return;

    emit(current.copyWith(isLoadingMore: true));
    final nextPage = current.currentPage + 1;

    final result = await searchListings(
      SearchQuery(
        query: current.query,
        filter: current.filter,
        page: nextPage,
        pageSize: _pageSize,
      ),
    );
    result.fold(
      (_) => emit(current.copyWith(isLoadingMore: false)),
      (page) => emit(current.copyWith(
        listings: [...current.listings, ...page.listings],
        total: page.total,
        currentPage: nextPage,
        isLoadingMore: false,
      )),
    );
  }

  void _onFilterChanged(
      SearchResultFilterChanged event, Emitter<SearchResultState> emit) {
    final current = state;
    if (current is SearchResultLoaded) {
      add(SearchResultLoad(query: current.query, filter: event.filter));
    }
  }

  void _onSortChanged(
      SearchResultSortChanged event, Emitter<SearchResultState> emit) {
    final current = state;
    if (current is SearchResultLoaded) {
      emit(current.copyWith(
          filter: current.filter.copyWith(sortBy: event.sortBy)));
    }
  }

  void _onToggleSaved(
      SearchResultToggleSaved event, Emitter<SearchResultState> emit) {
    final current = state;
    if (current is SearchResultLoaded) {
      final updated = Set<String>.from(current.savedIds);
      if (updated.contains(event.listingId)) {
        updated.remove(event.listingId);
      } else {
        updated.add(event.listingId);
      }
      emit(current.copyWith(savedIds: updated));
    }
  }

  void _onListingUpdatedSocket(
    SearchResultListingUpdatedSocket event,
    Emitter<SearchResultState> emit,
  ) {
    final current = state;
    if (current is! SearchResultLoaded) return;

    final d = event.data;
    final id = d['id'] as String?;
    if (id == null) return;

    final updated = current.listings.map((l) {
      if (l.id != id) return l;
      return ListingEntity(
        id: l.id,
        title: d['title'] as String? ?? l.title,
        locality: d['locality'] as String? ?? l.locality,
        city: d['city'] as String? ?? l.city,
        price: (d['price'] as num?)?.toDouble() ?? l.price,
        type: d['type'] as String? ?? l.type,
        listingFor: d['listingFor'] as String? ?? l.listingFor,
        imageUrl: d['imageUrl'] as String? ?? l.imageUrl,
        isPremium: d['isPremium'] as bool? ?? l.isPremium,
        isBoosted: d['isBoosted'] as bool? ?? l.isBoosted,
        bedrooms: d['bedrooms'] as int? ?? l.bedrooms,
        areaSqft: (d['areaSqft'] as num?)?.toDouble() ?? l.areaSqft,
        latitude: (d['latitude'] as num?)?.toDouble() ?? l.latitude,
        longitude: (d['longitude'] as num?)?.toDouble() ?? l.longitude,
        amenities:
            (d['amenities'] as List?)?.cast<String>() ?? l.amenities,
      );
    }).toList();

    emit(current.copyWith(listings: updated));
  }
}
