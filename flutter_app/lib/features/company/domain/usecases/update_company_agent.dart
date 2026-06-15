import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_agent_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class UpdateCompanyAgent implements UseCase<CompanyAgentEntity, UpdateCompanyAgentParams> {
  final CompanyDashboardRepository repository;
  const UpdateCompanyAgent(this.repository);

  @override
  Future<Either<Failure, CompanyAgentEntity>> call(UpdateCompanyAgentParams params) =>
      repository.updateAgent(
        params.id,
        name: params.name,
        email: params.email,
        phone: params.phone,
        isActive: params.isActive,
      );
}

class UpdateCompanyAgentParams extends Equatable {
  final String id;
  final String? name;
  final String? email;
  final String? phone;
  final bool? isActive;

  const UpdateCompanyAgentParams({
    required this.id,
    this.name,
    this.email,
    this.phone,
    this.isActive,
  });

  @override
  List<Object?> get props => [id, name, email, phone, isActive];
}
