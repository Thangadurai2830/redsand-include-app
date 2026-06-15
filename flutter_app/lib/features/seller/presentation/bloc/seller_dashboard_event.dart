part of 'seller_dashboard_bloc.dart';

abstract class SellerDashboardEvent extends Equatable {
  const SellerDashboardEvent();

  @override
  List<Object?> get props => [];
}

class SellerDashboardStarted extends SellerDashboardEvent {
  const SellerDashboardStarted();
}

class SellerDashboardRefreshed extends SellerDashboardEvent {
  const SellerDashboardRefreshed();
}

class SellerDashboardStatusFilterChanged extends SellerDashboardEvent {
  final SellerListingStatus? status;

  const SellerDashboardStatusFilterChanged(this.status);

  @override
  List<Object?> get props => [status];
}

class SellerDashboardFeatureRequested extends SellerDashboardEvent {
  final String listingId;

  const SellerDashboardFeatureRequested(this.listingId);

  @override
  List<Object?> get props => [listingId];
}

class SellerDashboardMessageCleared extends SellerDashboardEvent {
  const SellerDashboardMessageCleared();
}
