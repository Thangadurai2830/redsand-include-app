part of 'add_listing_bloc.dart';

abstract class AddListingEvent extends Equatable {
  const AddListingEvent();
  @override
  List<Object?> get props => [];
}

// Navigation
class AddListingStepAdvanced extends AddListingEvent {
  const AddListingStepAdvanced();
}

class AddListingStepBacked extends AddListingEvent {
  const AddListingStepBacked();
}

class AddListingStepJumped extends AddListingEvent {
  final int step;
  const AddListingStepJumped(this.step);
  @override
  List<Object?> get props => [step];
}

// Step 1 — Basic
class AddListingBasicUpdated extends AddListingEvent {
  final ListingFor? listingFor;
  final PropertyType? propertyType;
  final BhkType? bhk;
  final int? floor;
  final int? totalFloors;
  final FurnishingStatus? furnishingStatus;
  final TenantPreference? tenantPreference;
  final String? title;

  const AddListingBasicUpdated({
    this.listingFor,
    this.propertyType,
    this.bhk,
    this.floor,
    this.totalFloors,
    this.furnishingStatus,
    this.tenantPreference,
    this.title,
  });

  @override
  List<Object?> get props => [
        listingFor,
        propertyType,
        bhk,
        floor,
        totalFloors,
        furnishingStatus,
        tenantPreference,
        title
      ];
}

// Step 2 — Price
class AddListingPriceUpdated extends AddListingEvent {
  final double? rent;
  final double? deposit;
  final double? maintenanceCharges;
  final String? availableFrom;

  const AddListingPriceUpdated({
    this.rent,
    this.deposit,
    this.maintenanceCharges,
    this.availableFrom,
  });

  @override
  List<Object?> get props => [rent, deposit, maintenanceCharges, availableFrom];
}

// Step 3 — Amenities
class AddListingAmenityToggled extends AddListingEvent {
  final String amenityKey;
  final bool value;

  const AddListingAmenityToggled(
      {required this.amenityKey, required this.value});

  @override
  List<Object?> get props => [amenityKey, value];
}

class AddListingCustomAmenityAdded extends AddListingEvent {
  final String amenity;
  const AddListingCustomAmenityAdded(this.amenity);
  @override
  List<Object?> get props => [amenity];
}

class AddListingCustomAmenityRemoved extends AddListingEvent {
  final String amenity;
  const AddListingCustomAmenityRemoved(this.amenity);
  @override
  List<Object?> get props => [amenity];
}

class AddListingAiAmenitiesRequested extends AddListingEvent {
  const AddListingAiAmenitiesRequested();
}

// Step 4 — Media
class AddListingPhotosAdded extends AddListingEvent {
  final List<String> paths;
  const AddListingPhotosAdded(this.paths);
  @override
  List<Object?> get props => [paths];
}

class AddListingPhotoRemoved extends AddListingEvent {
  final String path;
  const AddListingPhotoRemoved(this.path);
  @override
  List<Object?> get props => [path];
}

class AddListingVideoAdded extends AddListingEvent {
  final String path;
  const AddListingVideoAdded(this.path);
  @override
  List<Object?> get props => [path];
}

class AddListingVideoRemoved extends AddListingEvent {
  final String path;
  const AddListingVideoRemoved(this.path);
  @override
  List<Object?> get props => [path];
}

class AddListingMediaUploadRequested extends AddListingEvent {
  final String listingId;
  const AddListingMediaUploadRequested(this.listingId);
  @override
  List<Object?> get props => [listingId];
}

// Step 5 — Map
class AddListingLocationUpdated extends AddListingEvent {
  final double latitude;
  final double longitude;
  final String address;
  final String locality;
  final String city;
  final String state;
  final String pincode;

  const AddListingLocationUpdated({
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.locality,
    required this.city,
    required this.state,
    required this.pincode,
  });

  @override
  List<Object?> get props =>
      [latitude, longitude, address, locality, city, state, pincode];
}

// Step 6 — AI description
class AddListingAiDescriptionRequested extends AddListingEvent {
  const AddListingAiDescriptionRequested();
}

class AddListingDescriptionEdited extends AddListingEvent {
  final String description;
  const AddListingDescriptionEdited(this.description);
  @override
  List<Object?> get props => [description];
}

// Submit
class AddListingSubmitted extends AddListingEvent {
  const AddListingSubmitted();
}

// Reset
class AddListingReset extends AddListingEvent {
  const AddListingReset();
}

class AddListingMessageCleared extends AddListingEvent {
  const AddListingMessageCleared();
}
