import '../../domain/entities/seller_buyer_inquiry_entity.dart';
import 'seller_dashboard_json.dart';

class SellerBuyerInquiryModel extends SellerBuyerInquiryEntity {
  const SellerBuyerInquiryModel({
    required super.id,
    required super.buyerName,
    required super.listingTitle,
    required super.budget,
    required super.phone,
    required super.email,
    required super.note,
    required super.requestedAt,
  });

  factory SellerBuyerInquiryModel.fromJson(Map<String, dynamic> json) {
    final item = unwrapObject(json);
    return SellerBuyerInquiryModel(
      id: stringValue(item, const ['_id', 'id']),
      buyerName: stringValue(item, const ['buyer_name', 'name', 'user_name']),
      listingTitle:
          stringValue(item, const ['listing_title', 'property_title', 'title']),
      budget:
          stringValue(item, const ['budget', 'budget_range', 'price_range']),
      phone: stringValue(item, const ['phone', 'mobile']),
      email: stringValue(item, const ['email', 'email_address', 'contact']),
      note: stringValue(item, const ['note', 'message', 'remarks']),
      requestedAt: dateTimeValue(item,
          const ['requested_at', 'requestedAt', 'created_at', 'inquiry_date']),
    );
  }
}
