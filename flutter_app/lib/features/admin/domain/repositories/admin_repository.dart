import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/admin_audit_log_entity.dart';
import '../entities/admin_dispute_entity.dart';
import '../entities/admin_feature_flag_entity.dart';
import '../entities/admin_listing_entity.dart';
import '../entities/admin_moderation_entity.dart';
import '../entities/admin_stats_entity.dart';
import '../entities/admin_user_entity.dart';
import '../entities/pagination_meta.dart';

abstract class AdminRepository {
  // Dashboard
  Future<Either<Failure, AdminDashboardStatsEntity>> getDashboardStats();

  // Platform stats
  Future<Either<Failure, AdminPlatformStatsEntity>> getPlatformStats();

  // Users
  Future<Either<Failure, PaginatedResult<AdminUserEntity>>> getUsers({int page = 1, int limit = 20, String? role});
  Future<Either<Failure, AdminUserEntity>> getUserById(String id);
  Future<Either<Failure, AdminUserEntity>> updateUser(String id, Map<String, dynamic> data);
  Future<Either<Failure, AdminUserEntity>> setUserStatus(String id, {required bool isActive});

  // Feature flags
  Future<Either<Failure, List<AdminFeatureFlagEntity>>> getFeatureFlags();
  Future<Either<Failure, AdminFeatureFlagEntity>> getFeatureFlag(String key);
  Future<Either<Failure, AdminFeatureFlagEntity>> updateFeatureFlag(String key, {bool? enabled, dynamic value});

  // Moderation
  Future<Either<Failure, PaginatedResult<AdminModerationEntity>>> getModerationQueue({int page = 1, int limit = 20});

  // Reports
  Future<Either<Failure, PaginatedResult<AdminModerationEntity>>> getReports({int page = 1, int limit = 20, String? status});
  Future<Either<Failure, AdminModerationEntity>> resolveReport(String id, {required String status, String? note});

  // Listings
  Future<Either<Failure, PaginatedResult<AdminListingEntity>>> getListings({int page = 1, int limit = 20, String? status, String? city});
  Future<Either<Failure, AdminListingEntity>> approveListing(String id);
  Future<Either<Failure, AdminListingEntity>> rejectListing(String id, {String? reason});

  // Audit logs
  Future<Either<Failure, PaginatedResult<AdminAuditLogEntity>>> getAuditLogs({int page = 1, int limit = 20});

  // Platform metrics
  Future<Either<Failure, Map<String, dynamic>>> getPlatformMetrics();

  // Cron jobs
  Future<Either<Failure, Map<String, dynamic>>> runExpireListings();
  Future<Either<Failure, Map<String, dynamic>>> runSendReminders();
  Future<Either<Failure, Map<String, dynamic>>> runGenerateReports();

  // Disputes
  Future<Either<Failure, PaginatedResult<AdminDisputeEntity>>> getDisputes({int page, int limit, String? status});
  Future<Either<Failure, AdminDisputeEntity>> getDisputeById(String id);
  Future<Either<Failure, AdminDisputeEntity>> resolveDispute(String id, {required String status, String? resolution});

  // Moderation actions
  Future<Either<Failure, AdminModerationEntity>> moderationAction(String type, String id, {required String action, String? reason});
}
