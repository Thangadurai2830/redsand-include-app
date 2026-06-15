import '../../../data/models/owner_dashboard_json.dart';
import '../../domain/entities/created_listing_entity.dart';

class CreatedListingModel extends CreatedListingEntity {
  const CreatedListingModel({
    required super.id,
    required super.title,
    required super.moderationStatus,
    super.moderationNote,
  });

  factory CreatedListingModel.fromJson(Map<String, dynamic> json) {
    final data = unwrapObject(json);
    final statusStr = stringValue(data, const ['moderation_status', 'status'],
        fallback: 'pending');
    return CreatedListingModel(
      id: stringValue(data, const ['id', 'listing_id'], fallback: ''),
      title: stringValue(data, const ['title', 'listing_title'],
          fallback: 'Untitled'),
      moderationStatus: _parseModerationStatus(statusStr),
      moderationNote: nullableStringValue(
          data, const ['moderation_note', 'note', 'reason']),
    );
  }

  static ModerationStatus _parseModerationStatus(String value) {
    switch (value.toLowerCase()) {
      case 'approved':
        return ModerationStatus.approved;
      case 'flagged':
        return ModerationStatus.flagged;
      default:
        return ModerationStatus.pending;
    }
  }
}
