import 'package:equatable/equatable.dart';

class AdminReviewerEntity extends Equatable {
  final String id;
  final String name;
  final String email;

  const AdminReviewerEntity({required this.id, required this.name, required this.email});

  @override
  List<Object?> get props => [id, name, email];
}

class AdminModerationEntity extends Equatable {
  final String id;
  final String entityType;
  final String entityId;
  final String status;
  final String? reason;
  final String? note;
  final AdminReviewerEntity? reviewer;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AdminModerationEntity({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.status,
    this.reason,
    this.note,
    this.reviewer,
    this.createdAt,
    this.updatedAt,
  });

  @override
  List<Object?> get props => [id, entityType, entityId, status, reason, note, reviewer, createdAt, updatedAt];
}
