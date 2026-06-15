import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_agent_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class GetCompanyAgents implements UseCase<List<CompanyAgentEntity>, NoParams> {
  final CompanyDashboardRepository repository;
  const GetCompanyAgents(this.repository);

  @override
  Future<Either<Failure, List<CompanyAgentEntity>>> call(NoParams params) =>
      repository.getAgents();
}
