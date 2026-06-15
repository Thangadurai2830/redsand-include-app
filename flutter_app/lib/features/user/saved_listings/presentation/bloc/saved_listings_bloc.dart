import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/error/failures.dart';
import '../../../home/domain/entities/listing_entity.dart';
import '../../domain/entities/saved_listing_entity.dart';
import '../../domain/usecases/add_saved_listing.dart';
import '../../domain/usecases/get_saved_listings.dart';
import '../../domain/usecases/remove_saved_listing.dart';
import 'saved_listings_event.dart';
import 'saved_listings_state.dart';

class SavedListingsBloc extends Bloc<SavedListingsEvent, SavedListingsState> {
  final GetSavedListings getSavedListings;
  final AddSavedListing addSavedListing;
  final RemoveSavedListing removeSavedListing;

  SavedListingsBloc({
    required this.getSavedListings,
    required this.addSavedListing,
    required this.removeSavedListing,
  }) : super(const SavedListingsState.initial()) {
    on<SavedListingsLoadRequested>(_onLoad);
    on<SavedListingsRefreshRequested>(_onRefresh);
    on<SavedListingsToggleSelectionRequested>(_onToggleSelection);
    on<SavedListingsAddRequested>(_onAdd);
    on<SavedListingsRemoveRequested>(_onRemove);
    on<SavedListingsClearMessageRequested>(_onClearMessage);
    on<SavedListingsClearSelectionRequested>(_onClearSelection);
    on<SavedListingsSavedSocket>(_onSavedSocket);
    on<SavedListingsUnsavedSocket>(_onUnsavedSocket);
    on<SavedListingUpdatedSocket>(_onListingUpdatedSocket);
  }

  Future<void> _onLoad(
    SavedListingsLoadRequested event,
    Emitter<SavedListingsState> emit,
  ) async {
    emit(state.copyWith(status: SavedListingsStatus.loading, message: null));
    final result = await getSavedListings();
    result.fold(
      (failure) => emit(state.copyWith(
        status: SavedListingsStatus.failure,
        message: _messageForFailure(failure),
      )),
      (listings) => emit(state.copyWith(
        status: SavedListingsStatus.loaded,
        listings: listings,
        selectedIds: state.selectedIds
            .intersection(listings.map((e) => e.listing.id).toSet()),
        removingIds: const {},
        message: null,
      )),
    );
  }

  Future<void> _onRefresh(
    SavedListingsRefreshRequested event,
    Emitter<SavedListingsState> emit,
  ) async {
    final result = await getSavedListings();
    result.fold(
      (failure) => emit(state.copyWith(
        status: SavedListingsStatus.failure,
        message: _messageForFailure(failure),
      )),
      (listings) => emit(state.copyWith(
        status: SavedListingsStatus.loaded,
        listings: listings,
        selectedIds: state.selectedIds
            .intersection(listings.map((e) => e.listing.id).toSet()),
        removingIds: const {},
        message: 'Saved listings refreshed',
      )),
    );
  }

  void _onToggleSelection(
    SavedListingsToggleSelectionRequested event,
    Emitter<SavedListingsState> emit,
  ) {
    final current = state;
    if (current.status == SavedListingsStatus.initial) return;

    final selected = Set<String>.from(current.selectedIds);
    if (selected.contains(event.listingId)) {
      selected.remove(event.listingId);
      emit(current.copyWith(
        selectedIds: selected,
        message: null,
      ));
      return;
    }

    if (selected.length >= 3) {
      emit(current.copyWith(message: 'You can compare up to 3 listings'));
      return;
    }

    selected.add(event.listingId);
    emit(current.copyWith(
      selectedIds: selected,
      message: null,
    ));
  }

  Future<void> _onAdd(
    SavedListingsAddRequested event,
    Emitter<SavedListingsState> emit,
  ) async {
    final result = await addSavedListing(event.listingId);
    result.fold(
      (failure) => emit(state.copyWith(message: _messageForFailure(failure))),
      (_) => emit(state.copyWith(message: 'Listing saved')),
    );
  }

  Future<void> _onRemove(
    SavedListingsRemoveRequested event,
    Emitter<SavedListingsState> emit,
  ) async {
    final current = state;
    if (current.removingIds.contains(event.listingId)) return;

    emit(current.copyWith(
      removingIds: {...current.removingIds, event.listingId},
      message: null,
    ));

    final result = await removeSavedListing(event.listingId);
    result.fold(
      (failure) => emit(state.copyWith(
        removingIds:
            state.removingIds.where((id) => id != event.listingId).toSet(),
        message: _messageForFailure(failure),
      )),
      (_) {
        final updatedListings = state.listings
            .where((entry) =>
                entry.listing.id != event.listingId &&
                entry.id != event.listingId)
            .toList();
        emit(state.copyWith(
          status: updatedListings.isEmpty
              ? SavedListingsStatus.loaded
              : SavedListingsStatus.loaded,
          listings: updatedListings,
          selectedIds:
              state.selectedIds.where((id) => id != event.listingId).toSet(),
          removingIds:
              state.removingIds.where((id) => id != event.listingId).toSet(),
          message: 'Removed from saved listings',
        ));
      },
    );
  }

  void _onClearMessage(
    SavedListingsClearMessageRequested event,
    Emitter<SavedListingsState> emit,
  ) {
    emit(state.copyWith(message: null));
  }

  void _onClearSelection(
    SavedListingsClearSelectionRequested event,
    Emitter<SavedListingsState> emit,
  ) {
    emit(state.copyWith(
      selectedIds: const {},
      message: null,
    ));
  }

  String _messageForFailure(Failure failure) {
    if (failure is CacheFailure) {
      return 'Unable to load saved listings right now';
    }
    return 'Something went wrong. Please try again.';
  }

  // ── WebSocket handlers ──────────────────────────────────────────────────────

  void _onSavedSocket(
    SavedListingsSavedSocket event,
    Emitter<SavedListingsState> emit,
  ) {
    final d = event.data;
    final listingId = d['id'] as String?;
    if (listingId == null) return;

    // Avoid duplicate if already in list.
    if (state.listings
        .any((e) => e.listing.id == listingId || e.id == listingId)) return;

    try {
      final listing = ListingEntity(
        id: listingId,
        title: d['title'] as String? ?? '',
        locality: d['locality'] as String? ?? '',
        city: d['city'] as String? ?? '',
        price: (d['price'] as num?)?.toDouble() ?? 0.0,
        type: d['type'] as String? ?? 'apartment',
        listingFor: d['listingFor'] as String? ?? 'rent',
        imageUrl: d['imageUrl'] as String? ?? '',
        isPremium: d['isPremium'] as bool? ?? false,
        isBoosted: d['isBoosted'] as bool? ?? false,
        bedrooms: d['bedrooms'] as int? ?? 0,
        areaSqft: (d['areaSqft'] as num?)?.toDouble() ?? 0.0,
        latitude: (d['latitude'] as num?)?.toDouble(),
        longitude: (d['longitude'] as num?)?.toDouble(),
        amenities: (d['amenities'] as List?)?.cast<String>() ?? const [],
      );
      final entry = SavedListingEntity(
        id: listingId,
        listing: listing,
        savedAt: DateTime.now(),
      );
      emit(state.copyWith(
        status: SavedListingsStatus.loaded,
        listings: [entry, ...state.listings],
        message: 'New listing saved',
      ));
    } catch (_) {}
  }

  void _onUnsavedSocket(
    SavedListingsUnsavedSocket event,
    Emitter<SavedListingsState> emit,
  ) {
    final updated = state.listings
        .where(
            (e) => e.listing.id != event.listingId && e.id != event.listingId)
        .toList();
    emit(state.copyWith(
      listings: updated,
      selectedIds:
          state.selectedIds.where((id) => id != event.listingId).toSet(),
      removingIds:
          state.removingIds.where((id) => id != event.listingId).toSet(),
      message: 'Listing removed from saved',
    ));
  }

  void _onListingUpdatedSocket(
    SavedListingUpdatedSocket event,
    Emitter<SavedListingsState> emit,
  ) {
    final d = event.data;
    final id = d['id'] as String?;
    if (id == null) return;

    final updated = state.listings.map((entry) {
      if (entry.listing.id != id) return entry;
      final old = entry.listing;
      return SavedListingEntity(
        id: entry.id,
        listing: ListingEntity(
          id: old.id,
          title: d['title'] as String? ?? old.title,
          locality: d['locality'] as String? ?? old.locality,
          city: d['city'] as String? ?? old.city,
          price: (d['price'] as num?)?.toDouble() ?? old.price,
          type: d['type'] as String? ?? old.type,
          listingFor: d['listingFor'] as String? ?? old.listingFor,
          imageUrl: d['imageUrl'] as String? ?? old.imageUrl,
          isPremium: d['isPremium'] as bool? ?? old.isPremium,
          isBoosted: d['isBoosted'] as bool? ?? old.isBoosted,
          bedrooms: d['bedrooms'] as int? ?? old.bedrooms,
          areaSqft: (d['areaSqft'] as num?)?.toDouble() ?? old.areaSqft,
          latitude: (d['latitude'] as num?)?.toDouble() ?? old.latitude,
          longitude: (d['longitude'] as num?)?.toDouble() ?? old.longitude,
          amenities: (d['amenities'] as List?)?.cast<String>() ?? old.amenities,
        ),
        savedAt: entry.savedAt,
      );
    }).toList();

    emit(state.copyWith(listings: updated));
  }
}
