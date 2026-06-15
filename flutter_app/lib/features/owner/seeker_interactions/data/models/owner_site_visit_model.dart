import '../../../../owner/data/models/owner_dashboard_json.dart';
import '../../domain/entities/owner_site_visit_entity.dart';

class OwnerSiteVisitModel extends OwnerSiteVisitEntity {
  const OwnerSiteVisitModel({
    required super.id,
    required super.seekerName,
    required super.seekerPhone,
    required super.seekerEmail,
    required super.listingId,
    required super.listingTitle,
    super.visitDate,
    required super.visitTime,
    required super.message,
    required super.status,
    super.requestedAt,
  });

  factory OwnerSiteVisitModel.fromJson(Map<String, dynamic> json) {
    final visit = unwrapObject(json);
    final seeker =
        normalizeMap(visit['seeker'] ?? visit['user'] ?? visit['buyer']);
    final listing = normalizeMap(visit['listing']);

    return OwnerSiteVisitModel(
      id: stringValue(visit, const ['id', 'visit_id', 'site_visit_id'],
          fallback: 'unknown-visit'),
      seekerName: stringValue(
        seeker,
        const ['name', 'full_name'],
        fallback: stringValue(
            visit, const ['seeker_name', 'buyer_name', 'user_name'],
            fallback: 'Seeker'),
      ),
      seekerPhone: stringValue(
        seeker,
        const ['phone', 'mobile', 'phone_number'],
        fallback: stringValue(visit, const ['phone', 'mobile'], fallback: ''),
      ),
      seekerEmail: stringValue(
        seeker,
        const ['email'],
        fallback: stringValue(visit, const ['email'], fallback: ''),
      ),
      listingId: stringValue(
        listing,
        const ['id', 'listing_id'],
        fallback: stringValue(visit, const ['listing_id', 'property_id'],
            fallback: ''),
      ),
      listingTitle: stringValue(
        listing,
        const ['title', 'name'],
        fallback: stringValue(visit, const ['listing_title', 'property_title'],
            fallback: 'Listing'),
      ),
      visitDate:
          dateTimeValue(visit, const ['visit_date', 'scheduled_date', 'date']),
      visitTime: stringValue(
          visit, const ['visit_time', 'scheduled_time', 'time'],
          fallback: 'Not specified'),
      message: stringValue(visit, const ['message', 'note', 'remarks'],
          fallback: 'No message'),
      status: siteVisitStatusFromApi(
        stringValue(visit, const ['status', 'visit_status'],
            fallback: 'pending'),
      ),
      requestedAt: dateTimeValue(visit, const ['created_at', 'requested_at']),
    );
  }
}
