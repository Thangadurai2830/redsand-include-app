import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/entities/listing_status.dart';
import '../../domain/usecases/create_listing.dart';
import '../../domain/usecases/delete_listing.dart';
import '../../domain/usecases/delete_listing_media.dart';
import '../../domain/usecases/get_listing_by_id.dart';
import '../../domain/usecases/get_listings.dart';
import '../../domain/usecases/update_listing.dart';
import '../../domain/usecases/update_listing_status.dart';

part 'listings_event.dart';
part 'listings_state.dart';

class ListingsBloc extends Bloc<ListingsEvent, ListingsState> {
  final GetListings getListings;
  final GetListingById getListingById;
  final CreateListingUseCase createListing;
  final UpdateListing updateListing;
  final DeleteListing deleteListing;
  final UpdateListingStatus updateListingStatus;
  final DeleteListingMediaUseCase deleteListingMedia;

  static const int _pageSize = 20;

  ListingsBloc({
    required this.getListings,
    required this.getListingById,
    required this.createListing,
    required this.updateListing,
    required this.deleteListing,
    required this.updateListingStatus,
    required this.deleteListingMedia,
  }) : super(const ListingsState()) {
    on<ListingsLoaded>(_onLoaded);
    on<ListingsRefreshed>(_onRefreshed);
    on<ListingsNextPageFetched>(_onNextPage);
    on<ListingsQueryChanged>(_onQueryChanged);
    on<ListingsFilterChanged>(_onFilterChanged);
    on<ListingDetailRequested>(_onDetailRequested);
    on<ListingCreateRequested>(_onCreateRequested);
    on<ListingUpdateRequested>(_onUpdateRequested);
    on<ListingDeleteRequested>(_onDeleteRequested);
    on<ListingStatusUpdateRequested>(_onStatusUpdateRequested);
    on<ListingMediaDeleteRequested>(_onMediaDeleteRequested);
    on<ListingsMessageCleared>(_onMessageCleared);
  }

  Future<void> _onLoaded(
      ListingsLoaded event, Emitter<ListingsState> emit) async {
    if (state.status == ListingsStatus.loading) return;
    emit(state.copyWith(status: ListingsStatus.loading, currentPage: 1));
    await _fetchPage(emit, page: 1, replace: true);
  }

  Future<void> _onRefreshed(
      ListingsRefreshed event, Emitter<ListingsState> emit) async {
    emit(state.copyWith(status: ListingsStatus.loading, currentPage: 1));
    await _fetchPage(emit, page: 1, replace: true);
  }

  Future<void> _onNextPage(
      ListingsNextPageFetched event, Emitter<ListingsState> emit) async {
    if (!state.hasMore || state.isLoadingMore) return;
    final nextPage = state.currentPage + 1;
    emit(state.copyWith(
        status: ListingsStatus.loadingMore, currentPage: nextPage));
    await _fetchPage(emit, page: nextPage, replace: false);
  }

  Future<void> _onQueryChanged(
      ListingsQueryChanged event, Emitter<ListingsState> emit) async {
    emit(state.copyWith(
        query: event.query, status: ListingsStatus.loading, currentPage: 1));
    await _fetchPage(emit, page: 1, replace: true);
  }

  Future<void> _onFilterChanged(
      ListingsFilterChanged event, Emitter<ListingsState> emit) async {
    emit(state.copyWith(
      filterListingFor: event.listingFor,
      filterType: event.type,
      filterCity: event.city,
      status: ListingsStatus.loading,
      currentPage: 1,
    ));
    await _fetchPage(emit, page: 1, replace: true);
  }

  Future<void> _fetchPage(
    Emitter<ListingsState> emit, {
    required int page,
    required bool replace,
  }) async {
    final result = await getListings(GetListingsParams(
      page: page,
      pageSize: _pageSize,
      query: state.query.isEmpty ? null : state.query,
      listingFor: state.filterListingFor,
      type: state.filterType,
      city: state.filterCity,
    ));

    result.fold(
      (failure) => emit(state.copyWith(
        status: ListingsStatus.failure,
        message: failure.message,
      )),
      (fetched) => emit(state.copyWith(
        status: ListingsStatus.loaded,
        listings: replace ? fetched : [...state.listings, ...fetched],
        hasMore: fetched.length >= _pageSize,
        currentPage: page,
      )),
    );
  }

  Future<void> _onDetailRequested(
      ListingDetailRequested event, Emitter<ListingsState> emit) async {
    emit(state.copyWith(
        mutationStatus: ListingMutationStatus.mutating,
        clearSelectedListing: true));
    final result = await getListingById(event.listingId);
    result.fold(
      (failure) => emit(state.copyWith(
        mutationStatus: ListingMutationStatus.failure,
        message: failure.message,
      )),
      (listing) => emit(state.copyWith(
        mutationStatus: ListingMutationStatus.idle,
        selectedListing: listing,
      )),
    );
  }

  Future<void> _onCreateRequested(
      ListingCreateRequested event, Emitter<ListingsState> emit) async {
    emit(state.copyWith(mutationStatus: ListingMutationStatus.mutating));
    final result = await createListing(event.fields);
    result.fold(
      (failure) => emit(state.copyWith(
        mutationStatus: ListingMutationStatus.failure,
        message: failure.message,
      )),
      (created) => emit(state.copyWith(
        mutationStatus: ListingMutationStatus.success,
        listings: [created, ...state.listings],
        message: 'Listing created successfully.',
      )),
    );
  }

  Future<void> _onUpdateRequested(
      ListingUpdateRequested event, Emitter<ListingsState> emit) async {
    emit(state.copyWith(mutationStatus: ListingMutationStatus.mutating));
    final result = await updateListing(
        UpdateListingParams(id: event.listingId, fields: event.fields));
    result.fold(
      (failure) => emit(state.copyWith(
        mutationStatus: ListingMutationStatus.failure,
        message: failure.message,
      )),
      (updated) => emit(state.copyWith(
        mutationStatus: ListingMutationStatus.success,
        listings: _replaceListing(state.listings, updated),
        selectedListing: updated,
        message: 'Listing updated successfully.',
      )),
    );
  }

  Future<void> _onDeleteRequested(
      ListingDeleteRequested event, Emitter<ListingsState> emit) async {
    emit(state.copyWith(
        deletingIds: {...state.deletingIds, event.listingId}));
    final result = await deleteListing(event.listingId);
    result.fold(
      (failure) => emit(state.copyWith(
        deletingIds: state.deletingIds.difference({event.listingId}),
        message: failure.message,
      )),
      (_) => emit(state.copyWith(
        listings:
            state.listings.where((l) => l.id != event.listingId).toList(),
        deletingIds: state.deletingIds.difference({event.listingId}),
        message: 'Listing deleted.',
      )),
    );
  }

  Future<void> _onStatusUpdateRequested(
      ListingStatusUpdateRequested event, Emitter<ListingsState> emit) async {
    emit(state.copyWith(mutationStatus: ListingMutationStatus.mutating));
    final result = await updateListingStatus(UpdateListingStatusParams(
        id: event.listingId, status: event.status));
    result.fold(
      (failure) => emit(state.copyWith(
        mutationStatus: ListingMutationStatus.failure,
        message: failure.message,
      )),
      (updated) => emit(state.copyWith(
        mutationStatus: ListingMutationStatus.success,
        listings: _replaceListing(state.listings, updated),
        selectedListing: updated,
        message: 'Status updated to ${event.status.label}.',
      )),
    );
  }

  Future<void> _onMediaDeleteRequested(
      ListingMediaDeleteRequested event, Emitter<ListingsState> emit) async {
    emit(state.copyWith(mutationStatus: ListingMutationStatus.mutating));
    final result = await deleteListingMedia(event.mediaId);
    result.fold(
      (failure) => emit(state.copyWith(
        mutationStatus: ListingMutationStatus.failure,
        message: failure.message,
      )),
      (_) => emit(state.copyWith(
        mutationStatus: ListingMutationStatus.success,
        message: 'Media removed.',
      )),
    );
  }

  void _onMessageCleared(
      ListingsMessageCleared event, Emitter<ListingsState> emit) {
    emit(state.copyWith(message: null, mutationStatus: ListingMutationStatus.idle));
  }

  List<ListingEntity> _replaceListing(
      List<ListingEntity> list, ListingEntity updated) {
    return list.map((l) => l.id == updated.id ? updated : l).toList();
  }
}

extension on Failure {
  String get message {
    if (this is NetworkFailure) return (this as NetworkFailure).message;
    return 'Something went wrong.';
  }
}
