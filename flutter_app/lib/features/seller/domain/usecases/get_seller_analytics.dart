import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/seller_analytics_entity.dart';
import '../repositories/seller_dashboard_repository.dart';

class GetSellerAnalytics implements UseCase<SellerAnalyticsEntity, NoParams> {
  final SellerDashboardRepository repository;

  GetSellerAnalytics(this.repository);

  @override
  Future<Either<Failure, SellerAnalyticsEntity>> call(NoParams params) {
    return repository.getAnalytics();
  }
}
