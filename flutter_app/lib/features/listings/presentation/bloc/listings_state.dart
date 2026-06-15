part of 'listings_bloc.dart';

enum ListingsStatus { initial, loading, loaded, loadingMore, failure }

enum ListingMutationStatus { idle, mutating, success, failure }

class ListingsState extends Equatable {
  final ListingsStatus status;
  final List<ListingEntity> listings;
  final ListingEntity? selectedListing;
  final bool hasMore;
  final int currentPage;
  final String query;
  final String? filterListingFor;
  final String? filterType;
  final String? filterCity;
  final ListingMutationStatus mutationStatus;
  final Set<String> deletingIds;
  final String? message;

  const ListingsState({
    this.status = ListingsStatus.initial,
    this.listings = const [],
    this.selectedListing,
    this.hasMore = true,
    this.currentPage = 1,
    this.query = '',
    this.filterListingFor,
    this.filterType,
    this.filterCity,
    this.mutationStatus = ListingMutationStatus.idle,
    this.deletingIds = const {},
    this.message,
  });

  bool get isLoading => status == ListingsStatus.loading;
  bool get isLoadingMore => status == ListingsStatus.loadingMore;
  bool get isMutating => mutationStatus == ListingMutationStatus.mutating;

  ListingsState copyWith({
    ListingsStatus? status,
    List<ListingEntity>? listings,
    ListingEntity? selectedListing,
    bool clearSelectedListing = false,
    bool? hasMore,
    int? currentPage,
    String? query,
    Object? filterListingFor = _unset,
    Object? filterType = _unset,
    Object? filterCity = _unset,
    ListingMutationStatus? mutationStatus,
    Set<String>? deletingIds,
    Object? message = _unset,
  }) {
    return ListingsState(
      status: status ?? this.status,
      listings: listings ?? this.listings,
      selectedListing: clearSelectedListing
          ? null
          : selectedListing ?? this.selectedListing,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      query: query ?? this.query,
      filterListingFor: filterListingFor == _unset
          ? this.filterListingFor
          : filterListingFor as String?,
      filterType:
          filterType == _unset ? this.filterType : filterType as String?,
      filterCity:
          filterCity == _unset ? this.filterCity : filterCity as String?,
      mutationStatus: mutationStatus ?? this.mutationStatus,
      deletingIds: deletingIds ?? this.deletingIds,
      message: message == _unset ? this.message : message as String?,
    );
  }

  @override
  List<Object?> get props => [
        status,
        listings,
        selectedListing,
        hasMore,
        currentPage,
        query,
        filterListingFor,
        filterType,
        filterCity,
        mutationStatus,
        deletingIds,
        message,
      ];
}

const _unset = Object();
