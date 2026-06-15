import 'package:equatable/equatable.dart';

class AdminDisputeEntity extends Equatable {
  final String id;
  final String type;
  final String status;
  final String reportedBy;
  final String? targetId;
  final String? targetType;
  final String? description;
  final String? resolution;
  final String? resolvedBy;
  final DateTime? resolvedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AdminDisputeEntity({
    required this.id,
    required this.type,
    required this.status,
    required this.reportedBy,
    this.targetId,
    this.targetType,
    this.description,
    this.resolution,
    this.resolvedBy,
    this.resolvedAt,
    this.createdAt,
    this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id, type, status, reportedBy, targetId, targetType,
        description, resolution, resolvedBy, resolvedAt,
        createdAt, updatedAt,
      ];
}
