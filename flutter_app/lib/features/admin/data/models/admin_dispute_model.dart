import '../../domain/entities/admin_dispute_entity.dart';
import 'admin_json_helpers.dart';

class AdminDisputeModel extends AdminDisputeEntity {
  const AdminDisputeModel({
    required super.id,
    required super.type,
    required super.status,
    required super.reportedBy,
    super.targetId,
    super.targetType,
    super.description,
    super.resolution,
    super.resolvedBy,
    super.resolvedAt,
    super.createdAt,
    super.updatedAt,
  });

  factory AdminDisputeModel.fromJson(Map<String, dynamic> json) {
    final m = unwrapObject(json);
    return AdminDisputeModel(
      id: strVal(m, const ['id', '_id']),
      type: strVal(m, const ['type', 'disputeType', 'dispute_type']),
      status: strVal(m, const ['status'], fallback: 'OPEN'),
      reportedBy: strVal(m, const ['reportedBy', 'reported_by', 'userId', 'user_id']),
      targetId: m['targetId'] as String? ?? m['target_id'] as String?,
      targetType: m['targetType'] as String? ?? m['target_type'] as String?,
      description: m['description'] as String?,
      resolution: m['resolution'] as String?,
      resolvedBy: m['resolvedBy'] as String? ?? m['resolved_by'] as String?,
      resolvedAt: dateVal(m, const ['resolvedAt', 'resolved_at']),
      createdAt: dateVal(m, const ['createdAt', 'created_at']),
      updatedAt: dateVal(m, const ['updatedAt', 'updated_at']),
    );
  }
}
