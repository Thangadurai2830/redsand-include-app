import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_project_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class GetCompanyProjects
    implements UseCase<List<CompanyProjectEntity>, NoParams> {
  final CompanyDashboardRepository repository;
  const GetCompanyProjects(this.repository);

  @override
  Future<Either<Failure, List<CompanyProjectEntity>>> call(NoParams params) =>
      repository.getProjects();
}
