import '../../domain/entities/seller_lead_entity.dart';
import 'seller_dashboard_json.dart';

class SellerLeadModel extends SellerLeadEntity {
  const SellerLeadModel({
    required super.id,
    required super.buyerName,
    required super.buyerEmail,
    required super.buyerPhone,
    required super.listingId,
    required super.listingTitle,
    required super.offerAmount,
    required super.counterOfferAmount,
    required super.status,
    required super.message,
    required super.createdAt,
  });

  factory SellerLeadModel.fromJson(Map<String, dynamic> json) {
    final item = unwrapObject(json);

    // buyer may be nested or flattened
    final buyerMap = item['buyer'] is Map
        ? normalizeMap(item['buyer'])
        : <String, dynamic>{};

    final buyerName = stringValue(item, const ['buyer_name']) .isNotEmpty
        ? stringValue(item, const ['buyer_name'])
        : stringValue(buyerMap, const ['name', 'user_name']);
    final buyerEmail = stringValue(item, const ['buyer_email']).isNotEmpty
        ? stringValue(item, const ['buyer_email'])
        : stringValue(buyerMap, const ['email']);
    final buyerPhone = stringValue(item, const ['buyer_phone']).isNotEmpty
        ? stringValue(item, const ['buyer_phone'])
        : stringValue(buyerMap, const ['phone', 'mobile']);

    // listing title may be nested or flattened
    final listingMap = item['listing'] is Map
        ? normalizeMap(item['listing'])
        : <String, dynamic>{};
    final listingTitle = stringValue(item, const ['listing_title', 'property_title', 'title']).isNotEmpty
        ? stringValue(item, const ['listing_title', 'property_title', 'title'])
        : stringValue(listingMap, const ['locality', 'address', 'title', 'city']);

    return SellerLeadModel(
      id: stringValue(item, const ['_id', 'id']),
      buyerName: buyerName,
      buyerEmail: buyerEmail,
      buyerPhone: buyerPhone,
      listingId: stringValue(item, const ['listing_id', 'listingId', 'property_id']),
      listingTitle: listingTitle,
      offerAmount: doubleValue(
          item, const ['offer_amount', 'offerAmount', 'amount', 'price']),
      counterOfferAmount: _nullableDouble(
          item, const ['counter_offer_amount', 'counterOfferAmount']),
      status: stringValue(item, const ['status', 'lead_status'], fallback: 'NEW'),
      message: stringValue(item, const ['message', 'note', 'remarks']),
      createdAt: dateTimeValue(
          item, const ['created_at', 'createdAt', 'inquiry_date']),
    );
  }

  static double? _nullableDouble(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is num) return value.toDouble();
      if (value is String && value.trim().isNotEmpty) {
        return double.tryParse(value.trim());
      }
    }
    return null;
  }
}
