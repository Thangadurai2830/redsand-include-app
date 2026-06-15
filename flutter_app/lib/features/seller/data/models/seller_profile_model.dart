import '../../domain/entities/seller_profile_entity.dart';
import 'seller_dashboard_json.dart';

class SellerProfileModel extends SellerProfileEntity {
  const SellerProfileModel({
    required super.id,
    required super.name,
    required super.email,
    required super.phone,
    required super.avatarUrl,
    required super.bio,
    required super.city,
    required super.totalListings,
    required super.totalSold,
    required super.rating,
    required super.isVerified,
    required super.memberSince,
  });

  factory SellerProfileModel.fromJson(Map<String, dynamic> json) {
    final item = unwrapObject(json);
    return SellerProfileModel(
      id: stringValue(item, const ['_id', 'id']),
      name: stringValue(item, const ['name', 'full_name', 'username']),
      email: stringValue(item, const ['email', 'email_address']),
      phone: stringValue(item, const ['phone', 'mobile', 'contact']),
      avatarUrl: stringValue(
          item, const ['avatar_url', 'avatarUrl', 'profile_image', 'photo']),
      bio: stringValue(item, const ['bio', 'description', 'about']),
      city: stringValue(item, const ['city', 'location']),
      totalListings: intValue(item, const ['total_listings', 'listings_count']),
      totalSold:
          intValue(item, const ['total_sold', 'sold_count', 'properties_sold']),
      rating: doubleValue(
          item, const ['rating', 'average_rating', 'seller_rating']),
      isVerified:
          boolValue(item, const ['is_verified', 'verified', 'isVerified']),
      memberSince: dateTimeValue(
          item, const ['member_since', 'created_at', 'joined_at']),
    );
  }
}
