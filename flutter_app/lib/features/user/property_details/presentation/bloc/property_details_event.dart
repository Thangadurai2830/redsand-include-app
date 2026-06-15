import 'package:equatable/equatable.dart';

import '../../../home/domain/entities/listing_entity.dart';

abstract class PropertyDetailsEvent extends Equatable {
  const PropertyDetailsEvent();

  @override
  List<Object?> get props => [];
}

class PropertyDetailsLoaded extends PropertyDetailsEvent {
  final ListingEntity listing;

  const PropertyDetailsLoaded(this.listing);

  @override
  List<Object?> get props => [listing];
}

class PropertyDetailsSaveRequested extends PropertyDetailsEvent {
  const PropertyDetailsSaveRequested();
}

class PropertyDetailsContactRevealRequested extends PropertyDetailsEvent {
  const PropertyDetailsContactRevealRequested();
}

// ── WebSocket events ──────────────────────────────────────────────────────────

/// Live viewer count changed for the currently open property.
class PropertyDetailsViewCountSocket extends PropertyDetailsEvent {
  final int viewCount;
  const PropertyDetailsViewCountSocket(this.viewCount);

  @override
  List<Object?> get props => [viewCount];
}

/// The currently open listing's data changed remotely (price, status, etc.).
class PropertyDetailsListingUpdatedSocket extends PropertyDetailsEvent {
  final Map<String, dynamic> data;
  const PropertyDetailsListingUpdatedSocket(this.data);

  @override
  List<Object?> get props => [data];
}

/// A new review was posted for the currently open property.
class PropertyDetailsReviewNewSocket extends PropertyDetailsEvent {
  final Map<String, dynamic> data;
  const PropertyDetailsReviewNewSocket(this.data);

  @override
  List<Object?> get props => [data];
}
