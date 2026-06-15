part of 'boost_listing_bloc.dart';

abstract class BoostListingEvent extends Equatable {
  const BoostListingEvent();
}

class BoostListingPlanSelected extends BoostListingEvent {
  final BoostPlan plan;
  const BoostListingPlanSelected(this.plan);

  @override
  List<Object?> get props => [plan];
}

class BoostListingSubmitted extends BoostListingEvent {
  const BoostListingSubmitted();

  @override
  List<Object?> get props => [];
}

class BoostListingMessageCleared extends BoostListingEvent {
  const BoostListingMessageCleared();

  @override
  List<Object?> get props => [];
}
