import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/admin_analytics_entity.dart';
import '../repositories/admin_dashboard_repository.dart';

class GetAdminAnalytics implements UseCase<AdminAnalyticsEntity, NoParams> {
  final AdminDashboardRepository repository;

  GetAdminAnalytics(this.repository);

  @override
  Future<Either<Failure, AdminAnalyticsEntity>> call(NoParams params) {
    return repository.getAnalytics();
  }
}
