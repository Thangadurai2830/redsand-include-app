import 'package:equatable/equatable.dart';

// Mirrors backend Prisma enums exactly
enum SellerListingPurpose { rent, sale }

enum SellerPropertyType { apartment, villa, house, plot, commercial, pg }

enum SellerFurnishingStatus { unfurnished, semiFurnished, fullyFurnished }

enum SellerListingType { directResale, newLaunch, underConstruction }

class CreateListingParams extends Equatable {
  final SellerListingPurpose purpose;
  final SellerPropertyType type;
  final int? bhk;
  final double area;
  final double? rent;
  final double? price;
  final SellerFurnishingStatus? furnishing;
  final SellerListingType? listingType;
  final String description;
  final List<String> amenities;
  final String address;
  final String city;
  final String locality;
  final double lat;
  final double lng;
  final String? reraId;

  const CreateListingParams({
    required this.purpose,
    required this.type,
    required this.area,
    required this.description,
    required this.address,
    required this.city,
    required this.locality,
    required this.lat,
    required this.lng,
    this.bhk,
    this.rent,
    this.price,
    this.furnishing,
    this.listingType,
    this.amenities = const [],
    this.reraId,
  });

  Map<String, dynamic> toJson() {
    final purposeMap = {
      SellerListingPurpose.rent: 'RENT',
      SellerListingPurpose.sale: 'SALE',
    };
    final typeMap = {
      SellerPropertyType.apartment: 'APARTMENT',
      SellerPropertyType.villa: 'VILLA',
      SellerPropertyType.house: 'APARTMENT',
      SellerPropertyType.plot: 'PLOT',
      SellerPropertyType.commercial: 'COMMERCIAL',
      SellerPropertyType.pg: 'PG',
    };
    final furnishingMap = {
      SellerFurnishingStatus.unfurnished: 'UNFURNISHED',
      SellerFurnishingStatus.semiFurnished: 'SEMI_FURNISHED',
      SellerFurnishingStatus.fullyFurnished: 'FULLY_FURNISHED',
    };
    final listingTypeMap = {
      SellerListingType.directResale: 'DIRECT_RESALE',
      SellerListingType.newLaunch: 'NEW_LAUNCH',
      SellerListingType.underConstruction: 'UNDER_CONSTRUCTION',
    };

    final body = <String, dynamic>{
      'purpose': purposeMap[purpose]!,
      'type': typeMap[type]!,
      'area': area,
      'description': description,
      'address': address,
      'city': city,
      'locality': locality,
      'lat': lat,
      'lng': lng,
      'amenities': amenities,
    };

    if (bhk != null) body['bhk'] = bhk;
    if (rent != null) body['rent'] = rent;
    if (price != null) body['price'] = price;
    if (furnishing != null) body['furnishing'] = furnishingMap[furnishing];
    if (listingType != null) body['listingType'] = listingTypeMap[listingType];
    if (reraId != null && reraId!.isNotEmpty) body['reraId'] = reraId;

    return body;
  }

  @override
  List<Object?> get props => [
        purpose, type, bhk, area, rent, price, furnishing,
        listingType, description, amenities, address, city,
        locality, lat, lng, reraId,
      ];
}

class UpdateListingParams extends Equatable {
  final String listingId;
  final String? status;
  final SellerListingPurpose? purpose;
  final SellerPropertyType? type;
  final int? bhk;
  final double? area;
  final double? rent;
  final double? price;
  final SellerFurnishingStatus? furnishing;
  final String? description;
  final List<String>? amenities;
  final String? address;
  final String? city;
  final String? locality;
  final double? lat;
  final double? lng;
  final String? reraId;

  const UpdateListingParams({
    required this.listingId,
    this.status,
    this.purpose,
    this.type,
    this.bhk,
    this.area,
    this.rent,
    this.price,
    this.furnishing,
    this.description,
    this.amenities,
    this.address,
    this.city,
    this.locality,
    this.lat,
    this.lng,
    this.reraId,
  });

  Map<String, dynamic> toJson() {
    final purposeMap = {
      SellerListingPurpose.rent: 'RENT',
      SellerListingPurpose.sale: 'SALE',
    };
    final typeMap = {
      SellerPropertyType.apartment: 'APARTMENT',
      SellerPropertyType.villa: 'VILLA',
      SellerPropertyType.house: 'APARTMENT',
      SellerPropertyType.plot: 'PLOT',
      SellerPropertyType.commercial: 'COMMERCIAL',
      SellerPropertyType.pg: 'PG',
    };
    final furnishingMap = {
      SellerFurnishingStatus.unfurnished: 'UNFURNISHED',
      SellerFurnishingStatus.semiFurnished: 'SEMI_FURNISHED',
      SellerFurnishingStatus.fullyFurnished: 'FULLY_FURNISHED',
    };

    final body = <String, dynamic>{};
    if (purpose != null) body['purpose'] = purposeMap[purpose];
    if (type != null) body['type'] = typeMap[type];
    if (bhk != null) body['bhk'] = bhk;
    if (area != null) body['area'] = area;
    if (rent != null) body['rent'] = rent;
    if (price != null) body['price'] = price;
    if (furnishing != null) body['furnishing'] = furnishingMap[furnishing];
    if (description != null) body['description'] = description;
    if (amenities != null) body['amenities'] = amenities;
    if (address != null) body['address'] = address;
    if (city != null) body['city'] = city;
    if (locality != null) body['locality'] = locality;
    if (lat != null) body['lat'] = lat;
    if (lng != null) body['lng'] = lng;
    if (reraId != null) body['reraId'] = reraId;
    return body;
  }

  @override
  List<Object?> get props => [
        listingId, purpose, type, bhk, area, rent, price,
        furnishing, description, amenities, address, city,
        locality, lat, lng, reraId,
      ];
}

class UploadListingMediaParams extends Equatable {
  final String listingId;
  final String filePath;

  const UploadListingMediaParams({
    required this.listingId,
    required this.filePath,
  });

  @override
  List<Object?> get props => [listingId, filePath];
}

class DeleteListingMediaParams extends Equatable {
  final String listingId;
  final String mediaId;

  const DeleteListingMediaParams({
    required this.listingId,
    required this.mediaId,
  });

  @override
  List<Object?> get props => [listingId, mediaId];
}

class CounterOfferParams extends Equatable {
  final String leadId;
  final double amount;
  final String? message;

  const CounterOfferParams({
    required this.leadId,
    required this.amount,
    this.message,
  });

  Map<String, dynamic> toJson() => {
        'counter_offer_amount': amount,
        if (message != null) 'message': message,
      };

  @override
  List<Object?> get props => [leadId, amount, message];
}
