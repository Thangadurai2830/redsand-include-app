import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/admin_analytics_entity.dart';
import '../../domain/entities/admin_user_entity.dart';
import '../../domain/repositories/admin_dashboard_repository.dart';
import '../datasources/admin_dashboard_remote_data_source.dart';

class AdminDashboardRepositoryImpl implements AdminDashboardRepository {
  final AdminDashboardRemoteDataSource remoteDataSource;

  AdminDashboardRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, List<AdminUserEntity>>> getUsers() async {
    try {
      final users = await remoteDataSource.getUsers();
      return Right(users);
    } catch (_) {
      return const Left(NetworkFailure());
    }
  }

  @override
  Future<Either<Failure, AdminAnalyticsEntity>> getAnalytics() async {
    try {
      final analytics = await remoteDataSource.getAnalytics();
      return Right(analytics);
    } catch (_) {
      return const Left(NetworkFailure());
    }
  }

  @override
  Future<Either<Failure, void>> toggleUserStatus(String userId, bool isActive) async {
    try {
      await remoteDataSource.toggleUserStatus(userId, isActive);
      return const Right(null);
    } catch (_) {
      return const Left(NetworkFailure());
    }
  }
}
