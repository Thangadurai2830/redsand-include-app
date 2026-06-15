import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../../../core/usecases/usecase.dart';
import '../../../domain/entities/company_agent_entity.dart';
import '../../../domain/usecases/add_company_agent.dart';
import '../../../domain/usecases/get_company_agents.dart';
import '../../../domain/usecases/update_company_agent.dart';

part 'company_agents_event.dart';
part 'company_agents_state.dart';

class CompanyAgentsBloc
    extends Bloc<CompanyAgentsEvent, CompanyAgentsState> {
  final GetCompanyAgents getCompanyAgents;
  final AddCompanyAgent addCompanyAgent;
  final UpdateCompanyAgent updateCompanyAgent;

  CompanyAgentsBloc({
    required this.getCompanyAgents,
    required this.addCompanyAgent,
    required this.updateCompanyAgent,
  }) : super(const CompanyAgentsState.initial()) {
    on<CompanyAgentsLoadRequested>(_onLoad);
    on<CompanyAgentAddRequested>(_onAdd);
    on<CompanyAgentUpdateRequested>(_onUpdate);
  }

  Future<void> _onLoad(
    CompanyAgentsLoadRequested event,
    Emitter<CompanyAgentsState> emit,
  ) async {
    emit(state.copyWith(status: CompanyAgentsStatus.loading));
    final result = await getCompanyAgents(const NoParams());
    result.fold(
      (_) => emit(state.copyWith(
          status: CompanyAgentsStatus.failure,
          errorMessage: 'Failed to load agents')),
      (agents) => emit(state.copyWith(
          status: CompanyAgentsStatus.loaded, agents: agents)),
    );
  }

  Future<void> _onAdd(
    CompanyAgentAddRequested event,
    Emitter<CompanyAgentsState> emit,
  ) async {
    emit(state.copyWith(status: CompanyAgentsStatus.saving));
    final result = await addCompanyAgent(AddCompanyAgentParams(
      name: event.name,
      email: event.email,
      phone: event.phone,
    ));
    result.fold(
      (_) => emit(state.copyWith(
          status: CompanyAgentsStatus.failure,
          errorMessage: 'Failed to add agent')),
      (agent) => emit(state.copyWith(
          status: CompanyAgentsStatus.loaded,
          agents: [...state.agents, agent],
          successMessage: 'Agent "${agent.name}" added')),
    );
  }

  Future<void> _onUpdate(
    CompanyAgentUpdateRequested event,
    Emitter<CompanyAgentsState> emit,
  ) async {
    emit(state.copyWith(status: CompanyAgentsStatus.saving));
    final result = await updateCompanyAgent(UpdateCompanyAgentParams(
      id: event.id,
      name: event.name,
      email: event.email,
      phone: event.phone,
      isActive: event.isActive,
    ));
    result.fold(
      (_) => emit(state.copyWith(
          status: CompanyAgentsStatus.failure,
          errorMessage: 'Failed to update agent')),
      (agent) => emit(state.copyWith(
          status: CompanyAgentsStatus.loaded,
          agents: state.agents.map((a) => a.id == agent.id ? agent : a).toList(),
          successMessage: 'Agent "${agent.name}" updated')),
    );
  }
}
