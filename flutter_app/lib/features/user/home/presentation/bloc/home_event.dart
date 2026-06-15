import 'package:equatable/equatable.dart';

abstract class HomeEvent extends Equatable {
  const HomeEvent();
  @override
  List<Object?> get props => [];
}

class LoadHomeData extends HomeEvent {
  final String listingFor;
  const LoadHomeData({this.listingFor = 'rent'});

  @override
  List<Object?> get props => [listingFor];
}

class ToggleListingFor extends HomeEvent {
  final String listingFor;
  const ToggleListingFor(this.listingFor);

  @override
  List<Object?> get props => [listingFor];
}

class SearchQueryChanged extends HomeEvent {
  final String query;
  const SearchQueryChanged(this.query);

  @override
  List<Object?> get props => [query];
}

class SubmitSearch extends HomeEvent {
  final String query;
  const SubmitSearch(this.query);

  @override
  List<Object?> get props => [query];
}

class ClearSearch extends HomeEvent {
  const ClearSearch();
}

class HomeRefreshRequested extends HomeEvent {
  const HomeRefreshRequested();
}

// ── WebSocket events ──────────────────────────────────────────────────────────

/// A listing that is currently displayed was updated live (price/status change).
class HomeListingUpdatedSocket extends HomeEvent {
  final Map<String, dynamic> data;
  const HomeListingUpdatedSocket(this.data);

  @override
  List<Object?> get props => [data];
}

/// A brand-new listing matching user interests arrived live.
class HomeListingNewSocket extends HomeEvent {
  final Map<String, dynamic> data;
  const HomeListingNewSocket(this.data);

  @override
  List<Object?> get props => [data];
}
