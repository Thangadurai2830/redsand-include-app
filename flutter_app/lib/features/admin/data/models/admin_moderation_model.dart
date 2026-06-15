import '../../domain/entities/admin_moderation_entity.dart';
import 'admin_json_helpers.dart';

class AdminReviewerModel extends AdminReviewerEntity {
  const AdminReviewerModel({required super.id, required super.name, required super.email});

  factory AdminReviewerModel.fromJson(Map<String, dynamic> json) {
    return AdminReviewerModel(
      id: strVal(json, const ['id', '_id']),
      name: strVal(json, const ['name']),
      email: strVal(json, const ['email']),
    );
  }
}

class AdminModerationModel extends AdminModerationEntity {
  const AdminModerationModel({
    required super.id,
    required super.entityType,
    required super.entityId,
    required super.status,
    super.reason,
    super.note,
    super.reviewer,
    super.createdAt,
    super.updatedAt,
  });

  factory AdminModerationModel.fromJson(Map<String, dynamic> json) {
    final m = unwrapObject(json);
    final reviewerJson = m['reviewer'];
    AdminReviewerEntity? reviewer;
    if (reviewerJson is Map<String, dynamic>) {
      reviewer = AdminReviewerModel.fromJson(reviewerJson);
    }

    return AdminModerationModel(
      id: strVal(m, const ['id', '_id']),
      entityType: strVal(m, const ['entityType', 'entity_type']),
      entityId: strVal(m, const ['entityId', 'entity_id']),
      status: strVal(m, const ['status'], fallback: 'PENDING'),
      reason: m['reason'] as String?,
      note: m['note'] as String?,
      reviewer: reviewer,
      createdAt: dateVal(m, const ['createdAt', 'created_at']),
      updatedAt: dateVal(m, const ['updatedAt', 'updated_at']),
    );
  }
}
