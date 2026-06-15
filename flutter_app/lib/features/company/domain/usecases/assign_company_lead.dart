import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_lead_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class AssignCompanyLead implements UseCase<CompanyLeadEntity, AssignCompanyLeadParams> {
  final CompanyDashboardRepository repository;
  const AssignCompanyLead(this.repository);

  @override
  Future<Either<Failure, CompanyLeadEntity>> call(AssignCompanyLeadParams params) =>
      repository.assignLead(params.leadId, params.agentId);
}

class AssignCompanyLeadParams extends Equatable {
  final String leadId;
  final String agentId;

  const AssignCompanyLeadParams({required this.leadId, required this.agentId});

  @override
  List<Object?> get props => [leadId, agentId];
}
