part of 'owner_dashboard_bloc.dart';

abstract class OwnerDashboardEvent extends Equatable {
  const OwnerDashboardEvent();

  @override
  List<Object?> get props => [];
}

class OwnerDashboardStarted extends OwnerDashboardEvent {
  const OwnerDashboardStarted();
}

class OwnerDashboardRefreshed extends OwnerDashboardEvent {
  const OwnerDashboardRefreshed();
}

class OwnerDashboardStatusFilterChanged extends OwnerDashboardEvent {
  final OwnerListingStatus? status;

  const OwnerDashboardStatusFilterChanged(this.status);

  @override
  List<Object?> get props => [status];
}

class OwnerDashboardMessageCleared extends OwnerDashboardEvent {
  const OwnerDashboardMessageCleared();
}

class OwnerProfileRequested extends OwnerDashboardEvent {
  const OwnerProfileRequested();
}

class OwnerProfileUpdateRequested extends OwnerDashboardEvent {
  final Map<String, dynamic> fields;

  const OwnerProfileUpdateRequested(this.fields);

  @override
  List<Object?> get props => [fields];
}

class OwnerProfileDeleteRequested extends OwnerDashboardEvent {
  const OwnerProfileDeleteRequested();
}
