import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_project_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class GetCompanyProject implements UseCase<CompanyProjectEntity, String> {
  final CompanyDashboardRepository repository;
  const GetCompanyProject(this.repository);

  @override
  Future<Either<Failure, CompanyProjectEntity>> call(String id) =>
      repository.getProject(id);
}
