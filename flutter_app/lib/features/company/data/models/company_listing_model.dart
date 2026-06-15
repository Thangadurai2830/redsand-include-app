import '../../domain/entities/company_listing_entity.dart';
import '../../domain/entities/company_listing_status.dart';
import 'company_dashboard_json.dart';

class CompanyListingModel extends CompanyListingEntity {
  const CompanyListingModel({
    required super.id,
    required super.title,
    required super.locality,
    required super.city,
    required super.imageUrl,
    required super.price,
    required super.bedrooms,
    required super.interestedClientsCount,
    required super.status,
    required super.isSponsored,
  });

  factory CompanyListingModel.fromJson(Map<String, dynamic> json) {
    final item = unwrapObject(json);
    return CompanyListingModel(
      id: stringValue(item, const ['_id', 'id']),
      title: stringValue(item, const ['title', 'name', 'property_name']),
      locality: stringValue(item, const ['locality', 'area', 'neighborhood']),
      city: stringValue(item, const ['city', 'location']),
      imageUrl: stringValue(
          item, const ['image_url', 'imageUrl', 'thumbnail', 'cover_image']),
      price: doubleValue(item, const ['price', 'asking_price', 'lease_price']),
      bedrooms: intValue(item, const ['bedrooms', 'beds', 'bhk']),
      interestedClientsCount: intValue(
          item, const ['interested_clients_count', 'leads', 'inquiries_count']),
      status:
          _parseStatus(stringValue(item, const ['status', 'listing_status'])),
      isSponsored:
          boolValue(item, const ['is_sponsored', 'sponsored', 'isSponsored']),
    );
  }

  static CompanyListingStatus _parseStatus(String raw) {
    return CompanyListingStatus.values.firstWhere(
      (s) => s.name == raw.toLowerCase(),
      orElse: () => CompanyListingStatus.draft,
    );
  }
}
