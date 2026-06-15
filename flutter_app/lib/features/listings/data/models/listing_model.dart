import '../../../owner/data/models/owner_dashboard_json.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/entities/listing_status.dart';

class ListingModel extends ListingEntity {
  const ListingModel({
    required super.id,
    required super.title,
    required super.locality,
    required super.city,
    super.state,
    super.pincode,
    required super.price,
    required super.type,
    required super.listingFor,
    required super.imageUrl,
    super.mediaUrls,
    required super.isPremium,
    required super.isBoosted,
    required super.bedrooms,
    required super.areaSqft,
    super.latitude,
    super.longitude,
    super.amenities,
    super.status,
    super.description,
    super.createdAt,
    super.updatedAt,
  });

  factory ListingModel.fromJson(Map<String, dynamic> json) {
    final d = unwrapObject(json);

    final rawMedia = d['media_urls'] ?? d['photos'] ?? d['images'];
    final mediaUrls = rawMedia is List
        ? rawMedia.whereType<String>().toList()
        : <String>[];

    final rawAmenities = d['amenities'];
    final amenities = rawAmenities is List
        ? rawAmenities.whereType<String>().toList()
        : <String>[];

    final imageUrl = stringValue(
      d,
      const ['image_url', 'thumbnail_url', 'cover_url', 'photo_url'],
      fallback: mediaUrls.isNotEmpty
          ? mediaUrls.first
          : 'https://images.unsplash.com/photo-1564013799919-ab600027ffc6?w=800&q=80',
    );

    return ListingModel(
      id: stringValue(d, const ['id', 'listing_id'], fallback: 'unknown'),
      title: stringValue(d, const ['title', 'name'], fallback: 'Untitled'),
      locality: stringValue(d, const ['locality', 'area', 'neighborhood'],
          fallback: 'Unknown locality'),
      city: stringValue(d, const ['city'], fallback: 'Unknown city'),
      state: nullableStringValue(d, const ['state']),
      pincode: nullableStringValue(d, const ['pincode', 'zip']),
      price: doubleValue(d, const ['price', 'rent', 'amount']),
      type: stringValue(d, const ['type', 'property_type'],
          fallback: 'apartment'),
      listingFor: stringValue(d, const ['listing_for', 'for'],
          fallback: 'rent'),
      imageUrl: imageUrl,
      mediaUrls: mediaUrls,
      isPremium: boolValue(d, const ['is_premium', 'premium']),
      isBoosted: boolValue(d, const ['is_boosted', 'boosted']),
      bedrooms: intValue(d, const ['bedrooms', 'bhk']),
      areaSqft: doubleValue(d, const ['area_sqft', 'area', 'size_sqft']),
      latitude: _optionalDouble(d['latitude'] ?? d['lat']),
      longitude: _optionalDouble(d['longitude'] ?? d['lng'] ?? d['lon']),
      amenities: amenities,
      status: listingStatusFromApi(
          stringValue(d, const ['status'], fallback: 'active')),
      description: nullableStringValue(d, const ['description']),
      createdAt: dateTimeValue(d, const ['created_at', 'createdAt']),
      updatedAt: dateTimeValue(d, const ['updated_at', 'updatedAt']),
    );
  }
}

double? _optionalDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}
