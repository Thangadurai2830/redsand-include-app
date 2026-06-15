part of 'manage_listing_bloc.dart';

abstract class ManageListingEvent extends Equatable {
  const ManageListingEvent();

  @override
  List<Object?> get props => [];
}

class ManageListingFieldChanged extends ManageListingEvent {
  final String? title;
  final String? locality;
  final String? city;
  final double? price;
  final int? bedrooms;
  final double? areaSqft;

  const ManageListingFieldChanged({
    this.title,
    this.locality,
    this.city,
    this.price,
    this.bedrooms,
    this.areaSqft,
  });

  @override
  List<Object?> get props => [title, locality, city, price, bedrooms, areaSqft];
}

class ManageListingSaved extends ManageListingEvent {
  const ManageListingSaved();
}

class ManageListingStatusChanged extends ManageListingEvent {
  final OwnerListingStatus status;

  const ManageListingStatusChanged(this.status);

  @override
  List<Object?> get props => [status];
}

class ManageListingDeleteRequested extends ManageListingEvent {
  const ManageListingDeleteRequested();
}

class ManageListingMediaUploadRequested extends ManageListingEvent {
  final String filePath;
  const ManageListingMediaUploadRequested(this.filePath);

  @override
  List<Object?> get props => [filePath];
}

class ManageListingMediaDeleteRequested extends ManageListingEvent {
  final String mediaId;
  const ManageListingMediaDeleteRequested(this.mediaId);

  @override
  List<Object?> get props => [mediaId];
}

class ManageListingMessageCleared extends ManageListingEvent {
  const ManageListingMessageCleared();
}
