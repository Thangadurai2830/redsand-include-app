import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/admin_audit_log_entity.dart';
import '../../domain/entities/admin_dispute_entity.dart';
import '../../domain/entities/admin_feature_flag_entity.dart';
import '../../domain/entities/admin_listing_entity.dart';
import '../../domain/entities/admin_moderation_entity.dart';
import '../../domain/entities/admin_stats_entity.dart';
import '../../domain/entities/admin_user_entity.dart';
import '../../domain/entities/pagination_meta.dart';
import '../../domain/repositories/admin_repository.dart';
import '../datasources/admin_remote_data_source.dart';

class AdminRepositoryImpl implements AdminRepository {
  final AdminRemoteDataSource remoteDataSource;

  AdminRepositoryImpl({required this.remoteDataSource});

  Future<Either<Failure, T>> _call<T>(Future<T> Function() fn) async {
    try {
      return Right(await fn());
    } on NetworkFailure catch (e) {
      return Left(e);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, AdminDashboardStatsEntity>> getDashboardStats() =>
      _call(() => remoteDataSource.getDashboardStats());

  @override
  Future<Either<Failure, AdminPlatformStatsEntity>> getPlatformStats() =>
      _call(() => remoteDataSource.getPlatformStats());

  @override
  Future<Either<Failure, PaginatedResult<AdminUserEntity>>> getUsers({int page = 1, int limit = 20, String? role}) =>
      _call(() => remoteDataSource.getUsers(page: page, limit: limit, role: role));

  @override
  Future<Either<Failure, AdminUserEntity>> getUserById(String id) =>
      _call(() => remoteDataSource.getUserById(id));

  @override
  Future<Either<Failure, AdminUserEntity>> updateUser(String id, Map<String, dynamic> data) =>
      _call(() => remoteDataSource.updateUser(id, data));

  @override
  Future<Either<Failure, AdminUserEntity>> setUserStatus(String id, {required bool isActive}) =>
      _call(() => remoteDataSource.setUserStatus(id, isActive: isActive));

  @override
  Future<Either<Failure, List<AdminFeatureFlagEntity>>> getFeatureFlags() =>
      _call(() => remoteDataSource.getFeatureFlags());

  @override
  Future<Either<Failure, AdminFeatureFlagEntity>> getFeatureFlag(String key) =>
      _call(() => remoteDataSource.getFeatureFlag(key));

  @override
  Future<Either<Failure, AdminFeatureFlagEntity>> updateFeatureFlag(String key, {bool? enabled, dynamic value}) =>
      _call(() => remoteDataSource.updateFeatureFlag(key, enabled: enabled, value: value));

  @override
  Future<Either<Failure, PaginatedResult<AdminModerationEntity>>> getModerationQueue({int page = 1, int limit = 20}) =>
      _call(() => remoteDataSource.getModerationQueue(page: page, limit: limit));

  @override
  Future<Either<Failure, PaginatedResult<AdminModerationEntity>>> getReports({int page = 1, int limit = 20, String? status}) =>
      _call(() => remoteDataSource.getReports(page: page, limit: limit, status: status));

  @override
  Future<Either<Failure, AdminModerationEntity>> resolveReport(String id, {required String status, String? note}) =>
      _call(() => remoteDataSource.resolveReport(id, status: status, note: note));

  @override
  Future<Either<Failure, PaginatedResult<AdminListingEntity>>> getListings({int page = 1, int limit = 20, String? status, String? city}) =>
      _call(() => remoteDataSource.getListings(page: page, limit: limit, status: status, city: city));

  @override
  Future<Either<Failure, AdminListingEntity>> approveListing(String id) =>
      _call(() => remoteDataSource.approveListing(id));

  @override
  Future<Either<Failure, AdminListingEntity>> rejectListing(String id, {String? reason}) =>
      _call(() => remoteDataSource.rejectListing(id, reason: reason));

  @override
  Future<Either<Failure, PaginatedResult<AdminAuditLogEntity>>> getAuditLogs({int page = 1, int limit = 20}) =>
      _call(() => remoteDataSource.getAuditLogs(page: page, limit: limit));

  @override
  Future<Either<Failure, Map<String, dynamic>>> getPlatformMetrics() =>
      _call(() => remoteDataSource.getPlatformMetrics());

  @override
  Future<Either<Failure, Map<String, dynamic>>> runExpireListings() =>
      _call(() => remoteDataSource.runExpireListings());

  @override
  Future<Either<Failure, Map<String, dynamic>>> runSendReminders() =>
      _call(() => remoteDataSource.runSendReminders());

  @override
  Future<Either<Failure, Map<String, dynamic>>> runGenerateReports() =>
      _call(() => remoteDataSource.runGenerateReports());

  @override
  Future<Either<Failure, PaginatedResult<AdminDisputeEntity>>> getDisputes({int page = 1, int limit = 20, String? status}) =>
      _call(() => remoteDataSource.getDisputes(page: page, limit: limit, status: status));

  @override
  Future<Either<Failure, AdminDisputeEntity>> getDisputeById(String id) =>
      _call(() => remoteDataSource.getDisputeById(id));

  @override
  Future<Either<Failure, AdminDisputeEntity>> resolveDispute(String id, {required String status, String? resolution}) =>
      _call(() => remoteDataSource.resolveDispute(id, status: status, resolution: resolution));

  @override
  Future<Either<Failure, AdminModerationEntity>> moderationAction(String type, String id, {required String action, String? reason}) =>
      _call(() => remoteDataSource.moderationAction(type, id, action: action, reason: reason));
}
