part of 'seller_leads_bloc.dart';

abstract class SellerLeadsEvent extends Equatable {
  const SellerLeadsEvent();

  @override
  List<Object?> get props => [];
}

class SellerLeadsStarted extends SellerLeadsEvent {
  const SellerLeadsStarted();
}

class SellerLeadsRefreshed extends SellerLeadsEvent {
  const SellerLeadsRefreshed();
}

class SellerLeadsCounterOfferRequested extends SellerLeadsEvent {
  final CounterOfferParams params;
  const SellerLeadsCounterOfferRequested(this.params);

  @override
  List<Object?> get props => [params];
}

class SellerLeadsMessageCleared extends SellerLeadsEvent {
  const SellerLeadsMessageCleared();
}
