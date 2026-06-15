import '../../domain/entities/company_unit_entity.dart';
import '../../domain/entities/unit_status.dart';
import 'company_dashboard_json.dart';

class CompanyUnitModel extends CompanyUnitEntity {
  const CompanyUnitModel({
    required super.id,
    required super.projectId,
    required super.name,
    required super.bhk,
    required super.area,
    required super.price,
    required super.floor,
    required super.status,
    required super.createdAt,
  });

  factory CompanyUnitModel.fromJson(Map<String, dynamic> json,
      {String projectId = ''}) {
    final item = unwrapObject(json);
    return CompanyUnitModel(
      id: stringValue(item, const ['id', '_id']),
      projectId:
          stringValue(item, const ['projectId', 'project_id'], fallback: projectId),
      name: stringValue(item, const ['name', 'unit_name']),
      bhk: _intOrNull(item['bhk'] ?? item['bedrooms']),
      area: doubleValue(item, const ['area', 'area_sqft']),
      price: doubleValue(item, const ['price', 'unit_price']),
      floor: _intOrNull(item['floor'] ?? item['floor_number']),
      status: UnitStatus.fromString(
          stringValue(item, const ['status'], fallback: 'pending')),
      createdAt: dateTimeValue(item, const ['createdAt', 'created_at']),
    );
  }

  static int? _intOrNull(Object? v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim());
    return null;
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'area': area,
        'price': price,
        if (bhk != null) 'bhk': bhk,
        if (floor != null) 'floor': floor,
      };
}
