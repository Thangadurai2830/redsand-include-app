import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_unit_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class GetCompanyUnits implements UseCase<List<CompanyUnitEntity>, String> {
  final CompanyDashboardRepository repository;
  const GetCompanyUnits(this.repository);

  @override
  Future<Either<Failure, List<CompanyUnitEntity>>> call(String projectId) =>
      repository.getUnits(projectId);
}
