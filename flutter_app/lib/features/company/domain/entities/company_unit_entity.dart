import 'package:equatable/equatable.dart';

import 'unit_status.dart';

class CompanyUnitEntity extends Equatable {
  final String id;
  final String projectId;
  final String name;
  final int? bhk;
  final double area;
  final double price;
  final int? floor;
  final UnitStatus status;
  final DateTime? createdAt;

  const CompanyUnitEntity({
    required this.id,
    required this.projectId,
    required this.name,
    required this.bhk,
    required this.area,
    required this.price,
    required this.floor,
    required this.status,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, projectId, name, bhk, area, price, floor, status, createdAt];
}
