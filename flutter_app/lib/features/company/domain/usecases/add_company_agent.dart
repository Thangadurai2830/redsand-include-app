import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_agent_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class AddCompanyAgentParams extends Equatable {
  final String name;
  final String email;
  final String phone;

  const AddCompanyAgentParams({
    required this.name,
    required this.email,
    required this.phone,
  });

  @override
  List<Object?> get props => [name, email, phone];
}

class AddCompanyAgent
    implements UseCase<CompanyAgentEntity, AddCompanyAgentParams> {
  final CompanyDashboardRepository repository;
  const AddCompanyAgent(this.repository);

  @override
  Future<Either<Failure, CompanyAgentEntity>> call(
          AddCompanyAgentParams params) =>
      repository.addAgent(
          name: params.name, email: params.email, phone: params.phone);
}
