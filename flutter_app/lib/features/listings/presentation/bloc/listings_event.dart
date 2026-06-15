part of 'listings_bloc.dart';

abstract class ListingsEvent extends Equatable {
  const ListingsEvent();

  @override
  List<Object?> get props => [];
}

class ListingsLoaded extends ListingsEvent {
  const ListingsLoaded();
}

class ListingsRefreshed extends ListingsEvent {
  const ListingsRefreshed();
}

class ListingsNextPageFetched extends ListingsEvent {
  const ListingsNextPageFetched();
}

class ListingsQueryChanged extends ListingsEvent {
  final String query;

  const ListingsQueryChanged(this.query);

  @override
  List<Object?> get props => [query];
}

class ListingsFilterChanged extends ListingsEvent {
  final String? listingFor;
  final String? type;
  final String? city;

  const ListingsFilterChanged({this.listingFor, this.type, this.city});

  @override
  List<Object?> get props => [listingFor, type, city];
}

class ListingDetailRequested extends ListingsEvent {
  final String listingId;

  const ListingDetailRequested(this.listingId);

  @override
  List<Object?> get props => [listingId];
}

class ListingCreateRequested extends ListingsEvent {
  final Map<String, dynamic> fields;

  const ListingCreateRequested(this.fields);

  @override
  List<Object?> get props => [fields];
}

class ListingUpdateRequested extends ListingsEvent {
  final String listingId;
  final Map<String, dynamic> fields;

  const ListingUpdateRequested({required this.listingId, required this.fields});

  @override
  List<Object?> get props => [listingId, fields];
}

class ListingDeleteRequested extends ListingsEvent {
  final String listingId;

  const ListingDeleteRequested(this.listingId);

  @override
  List<Object?> get props => [listingId];
}

class ListingStatusUpdateRequested extends ListingsEvent {
  final String listingId;
  final ListingStatus status;

  const ListingStatusUpdateRequested(
      {required this.listingId, required this.status});

  @override
  List<Object?> get props => [listingId, status];
}

class ListingMediaDeleteRequested extends ListingsEvent {
  final String mediaId;

  const ListingMediaDeleteRequested(this.mediaId);

  @override
  List<Object?> get props => [mediaId];
}

class ListingsMessageCleared extends ListingsEvent {
  const ListingsMessageCleared();
}
