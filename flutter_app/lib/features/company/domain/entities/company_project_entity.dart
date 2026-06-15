import 'package:equatable/equatable.dart';

import 'project_status.dart';
import 'company_unit_entity.dart';

class CompanyProjectEntity extends Equatable {
  final String id;
  final String companyId;
  final String name;
  final String description;
  final DateTime? launchDate;
  final String phase;
  final ProjectStatus status;
  final List<CompanyUnitEntity> units;
  final DateTime? createdAt;

  const CompanyProjectEntity({
    required this.id,
    required this.companyId,
    required this.name,
    required this.description,
    required this.launchDate,
    required this.phase,
    required this.status,
    required this.units,
    required this.createdAt,
  });

  int get unitCount => units.length;

  @override
  List<Object?> get props => [id, companyId, name, description, launchDate, phase, status, units, createdAt];
}
