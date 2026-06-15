part of 'company_leads_bloc.dart';

enum CompanyLeadsStatus { initial, loading, loaded, failure }

const _ldUnset = Object();

class CompanyLeadsState extends Equatable {
  final CompanyLeadsStatus status;
  final List<CompanyLeadEntity> leads;
  final LeadStatus? selectedStatus;
  final String? errorMessage;
  final String? successMessage;

  const CompanyLeadsState({
    required this.status,
    required this.leads,
    required this.selectedStatus,
    required this.errorMessage,
    required this.successMessage,
  });

  const CompanyLeadsState.initial()
      : status = CompanyLeadsStatus.initial,
        leads = const [],
        selectedStatus = null,
        errorMessage = null,
        successMessage = null;

  bool get isLoading => status == CompanyLeadsStatus.loading;

  List<CompanyLeadEntity> get filteredLeads {
    if (selectedStatus == null) return leads;
    return leads.where((l) => l.status == selectedStatus).toList();
  }

  CompanyLeadsState copyWith({
    CompanyLeadsStatus? status,
    List<CompanyLeadEntity>? leads,
    Object? selectedStatus = _ldUnset,
    bool clearStatus = false,
    Object? errorMessage = _ldUnset,
    Object? successMessage = _ldUnset,
  }) =>
      CompanyLeadsState(
        status: status ?? this.status,
        leads: leads ?? this.leads,
        selectedStatus: clearStatus
            ? null
            : (selectedStatus == _ldUnset
                ? this.selectedStatus
                : selectedStatus as LeadStatus?),
        errorMessage: errorMessage == _ldUnset ? this.errorMessage : errorMessage as String?,
        successMessage: successMessage == _ldUnset ? this.successMessage : successMessage as String?,
      );

  @override
  List<Object?> get props => [status, leads, selectedStatus, errorMessage, successMessage];
}
