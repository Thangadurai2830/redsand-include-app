import 'package:equatable/equatable.dart';
import '../../../../shared/filter/domain/entities/filter_entity.dart';
import '../../../home/domain/entities/listing_entity.dart';

abstract class SearchResultState extends Equatable {
  const SearchResultState();
  @override
  List<Object?> get props => [];
}

class SearchResultInitial extends SearchResultState {
  const SearchResultInitial();
}

class SearchResultLoading extends SearchResultState {
  const SearchResultLoading();
}

class SearchResultLoaded extends SearchResultState {
  final List<ListingEntity> listings;
  final String query;
  final FilterEntity filter;
  final Set<String> savedIds;
  final int total;
  final int currentPage;
  final bool isLoadingMore;

  const SearchResultLoaded({
    required this.listings,
    required this.query,
    required this.filter,
    this.savedIds = const {},
    this.total = 0,
    this.currentPage = 1,
    this.isLoadingMore = false,
  });

  bool get hasMore => listings.length < total;

  List<ListingEntity> get sorted {
    final list = List<ListingEntity>.from(listings);
    switch (filter.sortBy) {
      case 'price_asc':
        list.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'price_desc':
        list.sort((a, b) => b.price.compareTo(a.price));
        break;
      default:
        break;
    }
    return list;
  }

  SearchResultLoaded copyWith({
    List<ListingEntity>? listings,
    String? query,
    FilterEntity? filter,
    Set<String>? savedIds,
    int? total,
    int? currentPage,
    bool? isLoadingMore,
  }) {
    return SearchResultLoaded(
      listings: listings ?? this.listings,
      query: query ?? this.query,
      filter: filter ?? this.filter,
      savedIds: savedIds ?? this.savedIds,
      total: total ?? this.total,
      currentPage: currentPage ?? this.currentPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }

  @override
  List<Object?> get props =>
      [listings, query, filter, savedIds, total, currentPage, isLoadingMore];
}

class SearchResultError extends SearchResultState {
  final String message;
  const SearchResultError(this.message);

  @override
  List<Object?> get props => [message];
}
