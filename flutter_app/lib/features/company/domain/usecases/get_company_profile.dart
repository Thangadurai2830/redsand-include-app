import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_profile_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class GetCompanyProfile implements UseCase<CompanyProfileEntity, NoParams> {
  final CompanyDashboardRepository repository;
  const GetCompanyProfile(this.repository);

  @override
  Future<Either<Failure, CompanyProfileEntity>> call(NoParams params) =>
      repository.getProfile();
}
