import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_analytics_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class GetCompanyAnalytics implements UseCase<CompanyAnalyticsEntity, NoParams> {
  final CompanyDashboardRepository repository;

  GetCompanyAnalytics(this.repository);

  @override
  Future<Either<Failure, CompanyAnalyticsEntity>> call(NoParams params) {
    return repository.getAnalytics();
  }
}
