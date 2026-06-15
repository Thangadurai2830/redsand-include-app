part of 'seller_profile_bloc.dart';

abstract class SellerProfileEvent extends Equatable {
  const SellerProfileEvent();

  @override
  List<Object?> get props => [];
}

class SellerProfileStarted extends SellerProfileEvent {
  const SellerProfileStarted();
}

class SellerProfileRefreshed extends SellerProfileEvent {
  const SellerProfileRefreshed();
}
