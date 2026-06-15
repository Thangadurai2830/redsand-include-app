import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_lead_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class GetCompanyLeads implements UseCase<List<CompanyLeadEntity>, NoParams> {
  final CompanyDashboardRepository repository;
  const GetCompanyLeads(this.repository);

  @override
  Future<Either<Failure, List<CompanyLeadEntity>>> call(NoParams params) =>
      repository.getLeads();
}
