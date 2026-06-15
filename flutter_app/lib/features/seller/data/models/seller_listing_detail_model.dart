import '../../../../core/config/app_config.dart';
import '../../domain/entities/seller_listing_detail_entity.dart';
import '../../domain/entities/seller_listing_status.dart';
import 'seller_dashboard_json.dart';

class SellerListingMediaModel extends SellerListingMediaEntity {
  const SellerListingMediaModel({
    required super.id,
    required super.url,
    required super.type,
  });

  static String _toAbsoluteUrl(String path) {
    if (path.isEmpty) return path;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final base = AppConfig.apiBaseUrl.replaceAll(RegExp(r'/$'), '');
    return '$base$path';
  }

  factory SellerListingMediaModel.fromJson(Map<String, dynamic> json) {
    final item = normalizeMap(json);
    final raw = stringValue(
        item, const ['filePath', 'file_path', 'url', 'media_url', 'file_url', 'image_url']);
    return SellerListingMediaModel(
      id: stringValue(item, const ['_id', 'id']),
      url: _toAbsoluteUrl(raw),
      type: stringValue(item, const ['type', 'media_type', 'file_type'],
          fallback: 'image'),
    );
  }
}

class SellerListingDetailModel extends SellerListingDetailEntity {
  const SellerListingDetailModel({
    required super.id,
    required super.title,
    required super.description,
    required super.locality,
    required super.city,
    required super.state,
    required super.price,
    required super.bedrooms,
    required super.bathrooms,
    required super.areaSqFt,
    required super.propertyType,
    required super.status,
    required super.isFeatured,
    required super.media,
    required super.interestedBuyersCount,
    required super.listedAt,
    required super.updatedAt,
  });

  factory SellerListingDetailModel.fromJson(Map<String, dynamic> json) {
    final item = unwrapObject(json);

    final rawMedia = item['media'] ?? item['images'] ?? item['photos'];
    final media = rawMedia is List
        ? rawMedia
            .whereType<Map>()
            .map((m) => SellerListingMediaModel.fromJson(normalizeMap(m)))
            .toList(growable: false)
        : const <SellerListingMediaModel>[];

    return SellerListingDetailModel(
      id: stringValue(item, const ['_id', 'id']),
      title: stringValue(item, const ['title', 'name', 'property_name']),
      description: stringValue(item, const ['description', 'details', 'about']),
      locality: stringValue(item, const ['locality', 'area', 'neighborhood']),
      city: stringValue(item, const ['city', 'location']),
      state: stringValue(item, const ['state', 'province']),
      price: doubleValue(item, const ['price', 'asking_price', 'sale_price']),
      bedrooms: intValue(item, const ['bedrooms', 'beds', 'bhk']),
      bathrooms: intValue(item, const ['bathrooms', 'baths']),
      areaSqFt: doubleValue(
          item, const ['area_sq_ft', 'area', 'carpet_area', 'builtup_area']),
      propertyType:
          stringValue(item, const ['property_type', 'type', 'category']),
      status:
          _parseStatus(stringValue(item, const ['status', 'listing_status'])),
      isFeatured:
          boolValue(item, const ['is_featured', 'featured', 'isFeatured']),
      media: media,
      interestedBuyersCount: intValue(item, const [
        'interested_buyers_count',
        'interestedBuyersCount',
        'leads',
        'inquiries_count',
      ]),
      listedAt:
          dateTimeValue(item, const ['listed_at', 'created_at', 'listedAt']),
      updatedAt: dateTimeValue(item, const ['updated_at', 'updatedAt']),
    );
  }

  static SellerListingStatus _parseStatus(String raw) {
    return SellerListingStatus.values.firstWhere(
      (s) => s.name == raw.toLowerCase(),
      orElse: () => SellerListingStatus.draft,
    );
  }
}
