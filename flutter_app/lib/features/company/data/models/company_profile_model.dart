import '../../domain/entities/company_profile_entity.dart';
import 'company_dashboard_json.dart';

class CompanyProfileModel extends CompanyProfileEntity {
  const CompanyProfileModel({
    required super.id,
    required super.userId,
    required super.name,
    required super.reraId,
    required super.logo,
    required super.isVerified,
    required super.createdAt,
  });

  factory CompanyProfileModel.fromJson(Map<String, dynamic> json) {
    final item = unwrapObject(json);
    return CompanyProfileModel(
      id: stringValue(item, const ['id', '_id']),
      userId: stringValue(item, const ['userId', 'user_id']),
      name: stringValue(item, const ['name', 'company_name']),
      reraId: stringValue(item, const ['reraId', 'rera_id', 'rera']),
      logo: stringValue(item, const ['logo', 'logo_url', 'logoUrl']),
      isVerified: boolValue(item, const ['isVerified', 'is_verified', 'verified']),
      createdAt: dateTimeValue(item, const ['createdAt', 'created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'reraId': reraId,
        if (logo.isNotEmpty) 'logo': logo,
      };
}
