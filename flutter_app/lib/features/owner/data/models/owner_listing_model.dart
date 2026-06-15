import '../../../../core/config/app_config.dart';
import '../../domain/entities/owner_listing_entity.dart';
import '../../domain/entities/owner_listing_status.dart';
import 'owner_dashboard_json.dart';

class OwnerListingModel extends OwnerListingEntity {
  const OwnerListingModel({
    required super.id,
    required super.title,
    required super.locality,
    required super.city,
    required super.price,
    required super.imageUrl,
    required super.bedrooms,
    required super.areaSqft,
    required super.interestedBuyersCount,
    required super.status,
    super.media,
    super.updatedAt,
  });

  static String _toAbsoluteUrl(String path) {
    if (path.isEmpty) return path;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final base = AppConfig.apiBaseUrl.replaceAll(RegExp(r'/$'), '');
    return '$base$path';
  }

  static String _extractImageUrl(Map<String, dynamic> listing) {
    const fallback =
        'https://images.unsplash.com/photo-1564013799919-ab600027ffc6?w=800&q=80';
    final direct = stringValue(
        listing, const ['image_url', 'thumbnail_url', 'cover_url', 'photo_url']);
    if (direct.isNotEmpty) return _toAbsoluteUrl(direct);
    final media = listing['media'];
    if (media is List) {
      for (final item in media) {
        if (item is Map) {
          final t = item['type']?.toString().toUpperCase();
          final fp = item['filePath']?.toString() ?? item['file_path']?.toString() ?? '';
          if (fp.isNotEmpty && (t == null || t == 'IMAGE')) return _toAbsoluteUrl(fp);
        }
      }
    }
    return fallback;
  }

  static List<OwnerListingMediaEntity> _extractMedia(
      Map<String, dynamic> listing) {
    final raw = listing['media'];
    if (raw is! List) return const [];
    final result = <OwnerListingMediaEntity>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final t = item['type']?.toString().toUpperCase();
      if (t != null && t != 'IMAGE') continue;
      final id = item['id']?.toString() ?? '';
      final fp = item['filePath']?.toString() ??
          item['file_path']?.toString() ??
          item['url']?.toString() ??
          '';
      if (id.isEmpty || fp.isEmpty) continue;
      result.add(OwnerListingMediaEntity(id: id, url: _toAbsoluteUrl(fp)));
    }
    return result;
  }

  factory OwnerListingModel.fromJson(Map<String, dynamic> json) {
    final listing = unwrapObject(json);
    return OwnerListingModel(
      id: stringValue(listing, const ['id', 'listing_id'],
          fallback: 'unknown-listing'),
      title: stringValue(listing, const ['title', 'listing_title', 'name'],
          fallback: 'Untitled listing'),
      locality: stringValue(listing, const ['locality', 'area', 'neighborhood'],
          fallback: 'Unknown locality'),
      city: stringValue(listing, const ['city', 'location_city'],
          fallback: 'Unknown city'),
      price: doubleValue(
          listing, const ['price', 'amount', 'rent', 'monthly_rent']),
      imageUrl: _extractImageUrl(listing),
      bedrooms: intValue(listing, const ['bedrooms', 'bedroom_count', 'rooms']),
      areaSqft: doubleValue(listing, const ['area_sqft', 'area', 'size_sqft', 'bhk']),
      interestedBuyersCount: intValue(
        listing,
        const [
          'interested_buyers_count',
          'interested_count',
          'interest_count',
          'leads_count'
        ],
      ),
      status: ownerListingStatusFromApiValue(
        stringValue(listing, const ['status', 'listing_status'],
            fallback: 'pending'),
      ),
      media: _extractMedia(listing),
      updatedAt: dateTimeValue(
          listing, const ['updated_at', 'updatedAt', 'modified_at']),
    );
  }
}
