import '../../domain/entities/map_listing.dart';

class MapListingModel extends MapListing {
  const MapListingModel({
    required super.id,
    required super.title,
    required super.price,
    required super.listingFor,
    required super.latitude,
    required super.longitude,
    required super.city,
    required super.locality,
    super.imageUrl,
  });

  factory MapListingModel.fromJson(Map<String, dynamic> json) {
    return MapListingModel(
      id: json['id'] as String? ?? json['_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      listingFor: json['listing_for'] as String? ??
          json['listingFor'] as String? ??
          'rent',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      city: json['city'] as String? ?? '',
      locality: json['locality'] as String? ?? '',
      imageUrl: json['image_url'] as String? ??
          json['imageUrl'] as String? ??
          '',
    );
  }
}
