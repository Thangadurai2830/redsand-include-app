import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/admin_analytics_entity.dart';
import '../entities/admin_user_entity.dart';

abstract class AdminDashboardRepository {
  Future<Either<Failure, List<AdminUserEntity>>> getUsers();
  Future<Either<Failure, AdminAnalyticsEntity>> getAnalytics();
  Future<Either<Failure, void>> toggleUserStatus(String userId, bool isActive);
}
