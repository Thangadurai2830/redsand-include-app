part of 'manage_listing_bloc.dart';

enum ManageListingStatus { idle, saving, saved, deleting, deleted, failure }

class ManageListingState extends Equatable {
  final ManageListingStatus status;
  final OwnerListingEntity listing;
  final String listingId;
  final String title;
  final String locality;
  final String city;
  final double price;
  final int bedrooms;
  final double areaSqft;
  final bool isDirty;
  final bool navigateBack;
  final String? message;

  const ManageListingState({
    required this.status,
    required this.listing,
    required this.listingId,
    required this.title,
    required this.locality,
    required this.city,
    required this.price,
    required this.bedrooms,
    required this.areaSqft,
    required this.isDirty,
    this.navigateBack = false,
    this.message,
  });

  factory ManageListingState.fromListing(OwnerListingEntity listing) {
    return ManageListingState(
      status: ManageListingStatus.idle,
      listing: listing,
      listingId: listing.id,
      title: listing.title,
      locality: listing.locality,
      city: listing.city,
      price: listing.price,
      bedrooms: listing.bedrooms,
      areaSqft: listing.areaSqft,
      isDirty: false,
    );
  }

  bool get isSaving => status == ManageListingStatus.saving;

  ManageListingState copyWith({
    ManageListingStatus? status,
    OwnerListingEntity? listing,
    String? title,
    String? locality,
    String? city,
    double? price,
    int? bedrooms,
    double? areaSqft,
    bool? isDirty,
    bool? navigateBack,
    Object? message = _unset,
  }) {
    return ManageListingState(
      status: status ?? this.status,
      listing: listing ?? this.listing,
      listingId: listingId,
      title: title ?? this.title,
      locality: locality ?? this.locality,
      city: city ?? this.city,
      price: price ?? this.price,
      bedrooms: bedrooms ?? this.bedrooms,
      areaSqft: areaSqft ?? this.areaSqft,
      isDirty: isDirty ?? this.isDirty,
      navigateBack: navigateBack ?? this.navigateBack,
      message: message == _unset ? this.message : message as String?,
    );
  }

  @override
  List<Object?> get props => [
        status,
        listing,
        listingId,
        title,
        locality,
        city,
        price,
        bedrooms,
        areaSqft,
        isDirty,
        navigateBack,
        message,
      ];
}

const _unset = Object();
