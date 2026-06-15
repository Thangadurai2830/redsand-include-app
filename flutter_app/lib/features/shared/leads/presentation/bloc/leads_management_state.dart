import 'package:equatable/equatable.dart';

import '../../domain/entities/lead_entity.dart';

enum LeadsManagementStatus { initial, loading, success, failure }

class LeadsManagementState extends Equatable {
  final LeadsManagementStatus status;
  final LeadEntity? updatedLead;
  final String? message;

  const LeadsManagementState({
    required this.status,
    this.updatedLead,
    this.message,
  });

  const LeadsManagementState.initial()
      : status = LeadsManagementStatus.initial,
        updatedLead = null,
        message = null;

  LeadsManagementState copyWith({
    LeadsManagementStatus? status,
    LeadEntity? updatedLead,
    String? message,
    bool clearMessage = false,
  }) {
    return LeadsManagementState(
      status: status ?? this.status,
      updatedLead: updatedLead ?? this.updatedLead,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [status, updatedLead, message];
}
