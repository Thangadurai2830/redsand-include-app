import 'package:equatable/equatable.dart';

enum PropertyType { apartment, villa, house, plot, commercial, pg }

enum BhkType { studio, one, two, three, four, fivePlus }

enum FurnishingStatus { unfurnished, semifurnished, fullyfurnished }

enum TenantPreference { anyTenant, family, bachelor, company }

enum ListingFor { rent, sale, pgHostel }

class AddListingDraftEntity extends Equatable {
  // Step 1 — Basic
  final ListingFor listingFor;
  final PropertyType? propertyType;
  final BhkType? bhk;
  final int? floor;
  final int? totalFloors;
  final FurnishingStatus? furnishingStatus;
  final TenantPreference? tenantPreference;
  final String title;

  // Step 2 — Price
  final double? rent;
  final double? deposit;
  final double? maintenanceCharges;
  final String? availableFrom;

  // Step 3 — Amenities
  final bool hasParking;
  final bool hasLift;
  final bool hasGym;
  final bool hasPool;
  final bool hasSecurity;
  final bool hasWifi;
  final bool hasPowerBackup;
  final bool hasAc;
  final List<String> customAmenities;

  // Step 4 — Media (local file paths before upload)
  final List<String> photoPaths;
  final List<String> videoPaths;
  final List<String> uploadedPhotoUrls;
  final List<String> uploadedVideoUrls;

  // Step 5 — Map
  final double? latitude;
  final double? longitude;
  final String? address;
  final String? locality;
  final String? city;
  final String? state;
  final String? pincode;

  // Step 6 — AI generated
  final String aiDescription;
  final List<String> aiSuggestedAmenities;

  // Draft state
  final String? draftId;

  const AddListingDraftEntity({
    this.listingFor = ListingFor.rent,
    this.propertyType,
    this.bhk,
    this.floor,
    this.totalFloors,
    this.furnishingStatus,
    this.tenantPreference,
    this.title = '',
    this.rent,
    this.deposit,
    this.maintenanceCharges,
    this.availableFrom,
    this.hasParking = false,
    this.hasLift = false,
    this.hasGym = false,
    this.hasPool = false,
    this.hasSecurity = false,
    this.hasWifi = false,
    this.hasPowerBackup = false,
    this.hasAc = false,
    this.customAmenities = const [],
    this.photoPaths = const [],
    this.videoPaths = const [],
    this.uploadedPhotoUrls = const [],
    this.uploadedVideoUrls = const [],
    this.latitude,
    this.longitude,
    this.address,
    this.locality,
    this.city,
    this.state,
    this.pincode,
    this.aiDescription = '',
    this.aiSuggestedAmenities = const [],
    this.draftId,
  });

  AddListingDraftEntity copyWith({
    ListingFor? listingFor,
    PropertyType? propertyType,
    BhkType? bhk,
    int? floor,
    int? totalFloors,
    FurnishingStatus? furnishingStatus,
    TenantPreference? tenantPreference,
    String? title,
    double? rent,
    double? deposit,
    double? maintenanceCharges,
    String? availableFrom,
    bool? hasParking,
    bool? hasLift,
    bool? hasGym,
    bool? hasPool,
    bool? hasSecurity,
    bool? hasWifi,
    bool? hasPowerBackup,
    bool? hasAc,
    List<String>? customAmenities,
    List<String>? photoPaths,
    List<String>? videoPaths,
    List<String>? uploadedPhotoUrls,
    List<String>? uploadedVideoUrls,
    double? latitude,
    double? longitude,
    String? address,
    String? locality,
    String? city,
    String? state,
    String? pincode,
    String? aiDescription,
    List<String>? aiSuggestedAmenities,
    String? draftId,
  }) {
    return AddListingDraftEntity(
      listingFor: listingFor ?? this.listingFor,
      propertyType: propertyType ?? this.propertyType,
      bhk: bhk ?? this.bhk,
      floor: floor ?? this.floor,
      totalFloors: totalFloors ?? this.totalFloors,
      furnishingStatus: furnishingStatus ?? this.furnishingStatus,
      tenantPreference: tenantPreference ?? this.tenantPreference,
      title: title ?? this.title,
      rent: rent ?? this.rent,
      deposit: deposit ?? this.deposit,
      maintenanceCharges: maintenanceCharges ?? this.maintenanceCharges,
      availableFrom: availableFrom ?? this.availableFrom,
      hasParking: hasParking ?? this.hasParking,
      hasLift: hasLift ?? this.hasLift,
      hasGym: hasGym ?? this.hasGym,
      hasPool: hasPool ?? this.hasPool,
      hasSecurity: hasSecurity ?? this.hasSecurity,
      hasWifi: hasWifi ?? this.hasWifi,
      hasPowerBackup: hasPowerBackup ?? this.hasPowerBackup,
      hasAc: hasAc ?? this.hasAc,
      customAmenities: customAmenities ?? this.customAmenities,
      photoPaths: photoPaths ?? this.photoPaths,
      videoPaths: videoPaths ?? this.videoPaths,
      uploadedPhotoUrls: uploadedPhotoUrls ?? this.uploadedPhotoUrls,
      uploadedVideoUrls: uploadedVideoUrls ?? this.uploadedVideoUrls,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      locality: locality ?? this.locality,
      city: city ?? this.city,
      state: state ?? this.state,
      pincode: pincode ?? this.pincode,
      aiDescription: aiDescription ?? this.aiDescription,
      aiSuggestedAmenities: aiSuggestedAmenities ?? this.aiSuggestedAmenities,
      draftId: draftId ?? this.draftId,
    );
  }

  List<String> get allAmenities {
    final result = <String>[];
    if (hasParking) result.add('Parking');
    if (hasLift) result.add('Lift');
    if (hasGym) result.add('Gym');
    if (hasPool) result.add('Swimming Pool');
    if (hasSecurity) result.add('Security');
    if (hasWifi) result.add('Wi-Fi');
    if (hasPowerBackup) result.add('Power Backup');
    if (hasAc) result.add('Air Conditioning');
    result.addAll(customAmenities);
    return result;
  }

  bool get isStep1Valid =>
      propertyType != null && bhk != null && furnishingStatus != null;
  bool get isStep2Valid => rent != null && rent! > 0;
  bool get isStep3Valid => true;
  bool get isStep4Valid =>
      uploadedPhotoUrls.isNotEmpty || photoPaths.isNotEmpty;
  bool get isStep5Valid =>
      latitude != null && longitude != null && city != null && city!.isNotEmpty;

  @override
  List<Object?> get props => [
        listingFor,
        propertyType,
        bhk,
        floor,
        totalFloors,
        furnishingStatus,
        tenantPreference,
        title,
        rent,
        deposit,
        maintenanceCharges,
        availableFrom,
        hasParking,
        hasLift,
        hasGym,
        hasPool,
        hasSecurity,
        hasWifi,
        hasPowerBackup,
        hasAc,
        customAmenities,
        photoPaths,
        videoPaths,
        uploadedPhotoUrls,
        uploadedVideoUrls,
        latitude,
        longitude,
        address,
        locality,
        city,
        state,
        pincode,
        aiDescription,
        aiSuggestedAmenities,
        draftId,
      ];
}
