import '../../domain/entities/company_client_inquiry_entity.dart';
import 'company_dashboard_json.dart';

class CompanyClientInquiryModel extends CompanyClientInquiryEntity {
  const CompanyClientInquiryModel({
    required super.id,
    required super.clientName,
    required super.listingTitle,
    required super.budget,
    required super.phone,
    required super.email,
    required super.note,
    required super.requestedAt,
  });

  factory CompanyClientInquiryModel.fromJson(Map<String, dynamic> json) {
    final item = unwrapObject(json);
    return CompanyClientInquiryModel(
      id: stringValue(item, const ['_id', 'id']),
      clientName: stringValue(item, const ['client_name', 'name', 'user_name']),
      listingTitle:
          stringValue(item, const ['listing_title', 'property_title', 'title']),
      budget:
          stringValue(item, const ['budget', 'budget_range', 'price_range']),
      phone: stringValue(item, const ['phone', 'mobile', 'contact']),
      email: stringValue(item, const ['email', 'email_address']),
      note: stringValue(item, const ['note', 'message', 'remarks']),
      requestedAt: dateTimeValue(
          item, const ['requested_at', 'created_at', 'inquiry_date']),
    );
  }
}
