import '../../domain/entities/company_project_entity.dart';
import '../../domain/entities/project_status.dart';
import 'company_dashboard_json.dart';
import 'company_unit_model.dart';

class CompanyProjectModel extends CompanyProjectEntity {
  const CompanyProjectModel({
    required super.id,
    required super.companyId,
    required super.name,
    required super.description,
    required super.launchDate,
    required super.phase,
    required super.status,
    required super.units,
    required super.createdAt,
  });

  factory CompanyProjectModel.fromJson(Map<String, dynamic> json) {
    final item = unwrapObject(json);
    final rawUnits = item['units'];
    final units = rawUnits is List
        ? rawUnits
            .whereType<Map>()
            .map(normalizeMap)
            .map((u) => CompanyUnitModel.fromJson(u,
                projectId: stringValue(item, const ['id', '_id'])))
            .toList(growable: false)
        : const <CompanyUnitModel>[];

    return CompanyProjectModel(
      id: stringValue(item, const ['id', '_id']),
      companyId: stringValue(item, const ['companyId', 'company_id']),
      name: stringValue(item, const ['name', 'project_name']),
      description: stringValue(item, const ['description', 'desc']),
      launchDate:
          dateTimeValue(item, const ['launchDate', 'launch_date', 'startDate']),
      phase: stringValue(item, const ['phase']),
      status: ProjectStatus.fromString(
          stringValue(item, const ['status'], fallback: 'upcoming')),
      units: units,
      createdAt: dateTimeValue(item, const ['createdAt', 'created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        if (description.isNotEmpty) 'description': description,
        if (phase.isNotEmpty) 'phase': phase,
        'status': status.name.toUpperCase(),
        if (launchDate != null) 'launchDate': launchDate!.toIso8601String(),
      };
}
