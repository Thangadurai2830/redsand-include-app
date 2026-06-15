import '../../domain/entities/admin_audit_log_entity.dart';
import 'admin_json_helpers.dart';

class AuditLogUserModel extends AuditLogUserEntity {
  const AuditLogUserModel({required super.id, required super.name, required super.email});

  factory AuditLogUserModel.fromJson(Map<String, dynamic> json) {
    return AuditLogUserModel(
      id: strVal(json, const ['id', '_id']),
      name: strVal(json, const ['name']),
      email: strVal(json, const ['email']),
    );
  }
}

class AdminAuditLogModel extends AdminAuditLogEntity {
  const AdminAuditLogModel({
    required super.id,
    required super.action,
    required super.entityType,
    required super.entityId,
    super.oldVal,
    super.newVal,
    super.user,
    super.ts,
  });

  factory AdminAuditLogModel.fromJson(Map<String, dynamic> json) {
    final m = unwrapObject(json);
    final userJson = m['user'];
    AuditLogUserEntity? user;
    if (userJson is Map<String, dynamic>) {
      user = AuditLogUserModel.fromJson(userJson);
    }

    return AdminAuditLogModel(
      id: strVal(m, const ['id', '_id']),
      action: strVal(m, const ['action']),
      entityType: strVal(m, const ['entityType', 'entity_type']),
      entityId: strVal(m, const ['entityId', 'entity_id']),
      oldVal: m['oldVal'] ?? m['old_val'],
      newVal: m['newVal'] ?? m['new_val'],
      user: user,
      ts: dateVal(m, const ['ts', 'createdAt', 'created_at']),
    );
  }
}
