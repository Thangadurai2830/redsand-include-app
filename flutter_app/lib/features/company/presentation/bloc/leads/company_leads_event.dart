part of 'company_leads_bloc.dart';

abstract class CompanyLeadsEvent extends Equatable {
  const CompanyLeadsEvent();
  @override
  List<Object?> get props => [];
}

class CompanyLeadsLoadRequested extends CompanyLeadsEvent {
  const CompanyLeadsLoadRequested();
}

class CompanyLeadsFilterChanged extends CompanyLeadsEvent {
  final LeadStatus? status;
  const CompanyLeadsFilterChanged(this.status);
  @override
  List<Object?> get props => [status];
}

class CompanyLeadAssignRequested extends CompanyLeadsEvent {
  final String leadId;
  final String agentId;
  const CompanyLeadAssignRequested({required this.leadId, required this.agentId});
  @override
  List<Object?> get props => [leadId, agentId];
}
