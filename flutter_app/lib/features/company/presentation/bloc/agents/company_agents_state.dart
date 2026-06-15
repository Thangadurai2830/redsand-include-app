part of 'company_agents_bloc.dart';

enum CompanyAgentsStatus { initial, loading, loaded, saving, failure }

const _agUnset = Object();

class CompanyAgentsState extends Equatable {
  final CompanyAgentsStatus status;
  final List<CompanyAgentEntity> agents;
  final String? errorMessage;
  final String? successMessage;

  const CompanyAgentsState({
    required this.status,
    required this.agents,
    required this.errorMessage,
    required this.successMessage,
  });

  const CompanyAgentsState.initial()
      : status = CompanyAgentsStatus.initial,
        agents = const [],
        errorMessage = null,
        successMessage = null;

  bool get isLoading =>
      status == CompanyAgentsStatus.loading ||
      status == CompanyAgentsStatus.saving;

  int get activeCount => agents.where((a) => a.isActive).length;

  CompanyAgentsState copyWith({
    CompanyAgentsStatus? status,
    List<CompanyAgentEntity>? agents,
    Object? errorMessage = _agUnset,
    Object? successMessage = _agUnset,
  }) =>
      CompanyAgentsState(
        status: status ?? this.status,
        agents: agents ?? this.agents,
        errorMessage:
            errorMessage == _agUnset ? this.errorMessage : errorMessage as String?,
        successMessage: successMessage == _agUnset
            ? this.successMessage
            : successMessage as String?,
      );

  @override
  List<Object?> get props => [status, agents, errorMessage, successMessage];
}
