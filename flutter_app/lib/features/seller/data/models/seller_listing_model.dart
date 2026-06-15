import '../../../../core/config/app_config.dart';
import '../../domain/entities/seller_listing_entity.dart';
import '../../domain/entities/seller_listing_status.dart';
import 'seller_dashboard_json.dart';

class SellerListingModel extends SellerListingEntity {
  const SellerListingModel({
    required super.id,
    required super.title,
    required super.locality,
    required super.city,
    required super.imageUrl,
    required super.price,
    required super.bedrooms,
    required super.interestedBuyersCount,
    required super.status,
    required super.isFeatured,
  });

  static String _toAbsoluteUrl(String path) {
    if (path.isEmpty) return path;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final base = AppConfig.apiBaseUrl.replaceAll(RegExp(r'/$'), '');
    return '$base$path';
  }

  static String _extractImageUrl(Map<String, dynamic> item) {
    final direct = stringValue(
        item, const ['image_url', 'imageUrl', 'thumbnail', 'cover_image']);
    if (direct.isNotEmpty) return _toAbsoluteUrl(direct);
    final media = item['media'];
    if (media is List) {
      for (final m in media) {
        if (m is Map) {
          final t = m['type']?.toString().toUpperCase();
          final fp = m['filePath']?.toString() ?? m['file_path']?.toString() ?? '';
          if (fp.isNotEmpty && (t == null || t == 'IMAGE')) return _toAbsoluteUrl(fp);
        }
      }
    }
    return '';
  }

  factory SellerListingModel.fromJson(Map<String, dynamic> json) {
    final item = unwrapObject(json);

    return SellerListingModel(
      id: stringValue(item, const ['_id', 'id']),
      title: stringValue(item, const ['title', 'name', 'property_name']),
      locality: stringValue(item, const ['locality', 'area', 'neighborhood']),
      city: stringValue(item, const ['city', 'location']),
      imageUrl: _extractImageUrl(item),
      price: doubleValue(item, const ['price', 'asking_price', 'sale_price']),
      bedrooms: intValue(item, const ['bedrooms', 'beds', 'bhk']),
      interestedBuyersCount: intValue(item, const [
        'interested_buyers_count',
        'interestedBuyersCount',
        'leads',
        'inquiries_count'
      ]),
      status:
          _parseStatus(stringValue(item, const ['status', 'listing_status'])),
      isFeatured:
          boolValue(item, const ['is_featured', 'featured', 'isFeatured']),
    );
  }

  static SellerListingStatus _parseStatus(String raw) {
    return SellerListingStatus.values.firstWhere(
      (s) => s.name == raw.toLowerCase(),
      orElse: () => SellerListingStatus.draft,
    );
  }
}
