import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../../../core/usecases/usecase.dart';
import '../../../domain/entities/company_lead_entity.dart';
import '../../../domain/entities/lead_status.dart';
import '../../../domain/usecases/assign_company_lead.dart';
import '../../../domain/usecases/get_company_leads.dart';

part 'company_leads_event.dart';
part 'company_leads_state.dart';

class CompanyLeadsBloc extends Bloc<CompanyLeadsEvent, CompanyLeadsState> {
  final GetCompanyLeads getCompanyLeads;
  final AssignCompanyLead assignCompanyLead;

  CompanyLeadsBloc({
    required this.getCompanyLeads,
    required this.assignCompanyLead,
  }) : super(const CompanyLeadsState.initial()) {
    on<CompanyLeadsLoadRequested>(_onLoad);
    on<CompanyLeadsFilterChanged>(_onFilter);
    on<CompanyLeadAssignRequested>(_onAssign);
  }

  Future<void> _onLoad(
    CompanyLeadsLoadRequested event,
    Emitter<CompanyLeadsState> emit,
  ) async {
    emit(state.copyWith(status: CompanyLeadsStatus.loading));
    final result = await getCompanyLeads(const NoParams());
    result.fold(
      (_) => emit(state.copyWith(
          status: CompanyLeadsStatus.failure,
          errorMessage: 'Failed to load leads')),
      (leads) =>
          emit(state.copyWith(status: CompanyLeadsStatus.loaded, leads: leads)),
    );
  }

  void _onFilter(
    CompanyLeadsFilterChanged event,
    Emitter<CompanyLeadsState> emit,
  ) {
    emit(state.copyWith(
        selectedStatus: event.status, clearStatus: event.status == null));
  }

  Future<void> _onAssign(
    CompanyLeadAssignRequested event,
    Emitter<CompanyLeadsState> emit,
  ) async {
    final result = await assignCompanyLead(
      AssignCompanyLeadParams(leadId: event.leadId, agentId: event.agentId),
    );
    result.fold(
      (_) => emit(state.copyWith(errorMessage: 'Failed to assign lead')),
      (updated) => emit(state.copyWith(
        leads: state.leads.map((l) => l.id == updated.id ? updated : l).toList(),
        successMessage: 'Lead assigned successfully',
      )),
    );
  }
}
