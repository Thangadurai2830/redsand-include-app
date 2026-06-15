import '../../domain/entities/admin_user_entity.dart';
import 'admin_dashboard_json.dart';

class AdminUserModel extends AdminUserEntity {
  const AdminUserModel({
    required super.id,
    required super.name,
    required super.email,
    required super.role,
    required super.isActive,
    required super.createdAt,
  });

  factory AdminUserModel.fromJson(Map<String, dynamic> json) {
    final item = unwrapObject(json);
    return AdminUserModel(
      id: stringValue(item, const ['_id', 'id']),
      name: stringValue(item, const ['name', 'full_name', 'fullName']),
      email: stringValue(item, const ['email', 'email_address']),
      role: stringValue(item, const ['role', 'user_role']),
      isActive: boolValue(item, const ['is_active', 'isActive', 'active']),
      createdAt: dateTimeValue(
          item, const ['created_at', 'createdAt', 'registered_at']),
    );
  }
}
