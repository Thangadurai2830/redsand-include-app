part of 'company_agents_bloc.dart';

abstract class CompanyAgentsEvent extends Equatable {
  const CompanyAgentsEvent();
  @override
  List<Object?> get props => [];
}

class CompanyAgentsLoadRequested extends CompanyAgentsEvent {
  const CompanyAgentsLoadRequested();
}

class CompanyAgentAddRequested extends CompanyAgentsEvent {
  final String name;
  final String email;
  final String phone;

  const CompanyAgentAddRequested({
    required this.name,
    required this.email,
    required this.phone,
  });

  @override
  List<Object?> get props => [name, email, phone];
}

class CompanyAgentUpdateRequested extends CompanyAgentsEvent {
  final String id;
  final String? name;
  final String? email;
  final String? phone;
  final bool? isActive;

  const CompanyAgentUpdateRequested({
    required this.id,
    this.name,
    this.email,
    this.phone,
    this.isActive,
  });

  @override
  List<Object?> get props => [id, name, email, phone, isActive];
}
