import 'package:equatable/equatable.dart';

sealed class LeadsManagementEvent extends Equatable {
  const LeadsManagementEvent();

  @override
  List<Object?> get props => [];
}

class LeadAssignRequested extends LeadsManagementEvent {
  final String leadId;
  final String agentId;

  const LeadAssignRequested({required this.leadId, required this.agentId});

  @override
  List<Object?> get props => [leadId, agentId];
}

class LeadStatusUpdateRequested extends LeadsManagementEvent {
  final String leadId;
  final String status;
  final String? score;

  const LeadStatusUpdateRequested({
    required this.leadId,
    required this.status,
    this.score,
  });

  @override
  List<Object?> get props => [leadId, status, score];
}

class LeadCreateRequested extends LeadsManagementEvent {
  final String listingId;
  final String? message;

  const LeadCreateRequested({required this.listingId, this.message});

  @override
  List<Object?> get props => [listingId, message];
}

class LeadsManagementMessageCleared extends LeadsManagementEvent {
  const LeadsManagementMessageCleared();
}
