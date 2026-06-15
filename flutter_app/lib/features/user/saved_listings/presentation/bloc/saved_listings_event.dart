import 'package:equatable/equatable.dart';

abstract class SavedListingsEvent extends Equatable {
  const SavedListingsEvent();

  @override
  List<Object?> get props => [];
}

class SavedListingsLoadRequested extends SavedListingsEvent {
  const SavedListingsLoadRequested();
}

class SavedListingsRefreshRequested extends SavedListingsEvent {
  const SavedListingsRefreshRequested();
}

class SavedListingsToggleSelectionRequested extends SavedListingsEvent {
  final String listingId;

  const SavedListingsToggleSelectionRequested(this.listingId);

  @override
  List<Object?> get props => [listingId];
}

class SavedListingsAddRequested extends SavedListingsEvent {
  final String listingId;

  const SavedListingsAddRequested(this.listingId);

  @override
  List<Object?> get props => [listingId];
}

class SavedListingsRemoveRequested extends SavedListingsEvent {
  final String listingId;

  const SavedListingsRemoveRequested(this.listingId);

  @override
  List<Object?> get props => [listingId];
}

class SavedListingsClearMessageRequested extends SavedListingsEvent {
  const SavedListingsClearMessageRequested();
}

class SavedListingsClearSelectionRequested extends SavedListingsEvent {
  const SavedListingsClearSelectionRequested();
}

// ── WebSocket events ──────────────────────────────────────────────────────────

/// Server confirmed a listing was saved (another device / background action).
class SavedListingsSavedSocket extends SavedListingsEvent {
  final Map<String, dynamic> data;
  const SavedListingsSavedSocket(this.data);

  @override
  List<Object?> get props => [data];
}

/// Server confirmed a listing was removed from saved on another device.
class SavedListingsUnsavedSocket extends SavedListingsEvent {
  final String listingId;
  const SavedListingsUnsavedSocket(this.listingId);

  @override
  List<Object?> get props => [listingId];
}

/// A saved listing's data changed remotely (price, status, etc.).
class SavedListingUpdatedSocket extends SavedListingsEvent {
  final Map<String, dynamic> data;
  const SavedListingUpdatedSocket(this.data);

  @override
  List<Object?> get props => [data];
}
