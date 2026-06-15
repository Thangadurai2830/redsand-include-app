part of 'seller_listings_bloc.dart';

abstract class SellerListingsEvent extends Equatable {
  const SellerListingsEvent();
  @override
  List<Object?> get props => [];
}

class SellerListingsStarted extends SellerListingsEvent {
  const SellerListingsStarted();
}

class SellerListingsRefreshed extends SellerListingsEvent {
  const SellerListingsRefreshed();
}

class SellerListingsStatusFilterChanged extends SellerListingsEvent {
  final SellerListingStatus? status;
  const SellerListingsStatusFilterChanged(this.status);
  @override
  List<Object?> get props => [status];
}

class SellerListingDetailRequested extends SellerListingsEvent {
  final String listingId;
  const SellerListingDetailRequested(this.listingId);
  @override
  List<Object?> get props => [listingId];
}

class SellerListingCreateRequested extends SellerListingsEvent {
  final CreateListingParams params;
  const SellerListingCreateRequested(this.params);
  @override
  List<Object?> get props => [params];
}

class SellerListingUpdateRequested extends SellerListingsEvent {
  final UpdateListingParams params;
  const SellerListingUpdateRequested(this.params);
  @override
  List<Object?> get props => [params];
}

class SellerListingDeleteRequested extends SellerListingsEvent {
  final String listingId;
  const SellerListingDeleteRequested(this.listingId);
  @override
  List<Object?> get props => [listingId];
}

class SellerListingMediaUploadRequested extends SellerListingsEvent {
  final UploadListingMediaParams params;
  const SellerListingMediaUploadRequested(this.params);
  @override
  List<Object?> get props => [params];
}

class SellerListingMediaDeleteRequested extends SellerListingsEvent {
  final DeleteListingMediaParams params;
  const SellerListingMediaDeleteRequested(this.params);
  @override
  List<Object?> get props => [params];
}

class SellerListingsMessageCleared extends SellerListingsEvent {
  const SellerListingsMessageCleared();
}
