import '../../domain/entities/company_lead_entity.dart';
import '../../domain/entities/lead_status.dart';
import 'company_dashboard_json.dart';

class CompanyLeadModel extends CompanyLeadEntity {
  const CompanyLeadModel({
    required super.id,
    required super.listingId,
    required super.listingAddress,
    required super.listingCity,
    required super.buyerId,
    required super.buyerName,
    required super.buyerEmail,
    required super.buyerPhone,
    required super.status,
    required super.score,
    required super.assignedTo,
    required super.createdAt,
  });

  factory CompanyLeadModel.fromJson(Map<String, dynamic> json) {
    final item = unwrapObject(json);

    final listing = normalizeMap(item['listing']);
    final buyer = normalizeMap(item['buyer']);

    return CompanyLeadModel(
      id: stringValue(item, const ['id', '_id']),
      listingId: stringValue(
          listing.isNotEmpty ? listing : item, const ['id', 'listingId', 'listing_id']),
      listingAddress: stringValue(
          listing.isNotEmpty ? listing : item, const ['address', 'title', 'listing_title']),
      listingCity: stringValue(
          listing.isNotEmpty ? listing : item, const ['city', 'location']),
      buyerId: stringValue(
          buyer.isNotEmpty ? buyer : item, const ['id', 'buyerId', 'buyer_id']),
      buyerName: stringValue(
          buyer.isNotEmpty ? buyer : item, const ['name', 'buyer_name']),
      buyerEmail: stringValue(
          buyer.isNotEmpty ? buyer : item, const ['email']),
      buyerPhone: stringValue(
          buyer.isNotEmpty ? buyer : item, const ['phone', 'mobile']),
      status: LeadStatus.fromString(
          stringValue(item, const ['status'], fallback: 'new')),
      score: LeadScore.fromString(
          stringValue(item, const ['score'], fallback: 'cold')),
      assignedTo: item['assignedTo'] is String ? item['assignedTo'] as String : null,
      createdAt: dateTimeValue(item, const ['createdAt', 'created_at']),
    );
  }
}
