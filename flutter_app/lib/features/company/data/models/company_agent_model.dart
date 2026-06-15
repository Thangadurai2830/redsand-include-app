import '../../domain/entities/company_agent_entity.dart';
import 'company_dashboard_json.dart';

class CompanyAgentModel extends CompanyAgentEntity {
  const CompanyAgentModel({
    required super.id,
    required super.companyId,
    required super.name,
    required super.email,
    required super.phone,
    required super.isActive,
    required super.createdAt,
  });

  factory CompanyAgentModel.fromJson(Map<String, dynamic> json) {
    final item = unwrapObject(json);
    return CompanyAgentModel(
      id: stringValue(item, const ['id', '_id']),
      companyId: stringValue(item, const ['companyId', 'company_id']),
      name: stringValue(item, const ['name', 'agent_name']),
      email: stringValue(item, const ['email', 'email_address']),
      phone: stringValue(item, const ['phone', 'mobile', 'contact']),
      isActive: boolValue(item, const ['isActive', 'is_active', 'active'],
          fallback: true),
      createdAt: dateTimeValue(item, const ['createdAt', 'created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'phone': phone,
      };
}
