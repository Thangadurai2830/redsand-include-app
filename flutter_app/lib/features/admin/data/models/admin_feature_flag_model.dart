import '../../domain/entities/admin_feature_flag_entity.dart';
import 'admin_json_helpers.dart';

class AdminFeatureFlagModel extends AdminFeatureFlagEntity {
  const AdminFeatureFlagModel({
    required super.id,
    required super.key,
    required super.value,
    required super.enabled,
    super.updatedBy,
    super.updatedAt,
  });

  factory AdminFeatureFlagModel.fromJson(Map<String, dynamic> json) {
    final m = unwrapObject(json);
    return AdminFeatureFlagModel(
      id: strVal(m, const ['id', '_id']),
      key: strVal(m, const ['key']),
      value: m['value'],
      enabled: boolVal(m, const ['enabled']),
      updatedBy: m['updatedBy'] as String?,
      updatedAt: dateVal(m, const ['updatedAt', 'updated_at']),
    );
  }
}
