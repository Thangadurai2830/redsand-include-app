import 'package:equatable/equatable.dart';

class AuditLogUserEntity extends Equatable {
  final String id;
  final String name;
  final String email;

  const AuditLogUserEntity({required this.id, required this.name, required this.email});

  @override
  List<Object?> get props => [id, name, email];
}

class AdminAuditLogEntity extends Equatable {
  final String id;
  final String action;
  final String entityType;
  final String entityId;
  final dynamic oldVal;
  final dynamic newVal;
  final AuditLogUserEntity? user;
  final DateTime? ts;

  const AdminAuditLogEntity({
    required this.id,
    required this.action,
    required this.entityType,
    required this.entityId,
    this.oldVal,
    this.newVal,
    this.user,
    this.ts,
  });

  @override
  List<Object?> get props => [id, action, entityType, entityId, oldVal, newVal, user, ts];
}
