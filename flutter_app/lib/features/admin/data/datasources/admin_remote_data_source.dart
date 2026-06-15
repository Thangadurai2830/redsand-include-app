import 'package:dio/dio.dart';

import '../models/admin_audit_log_model.dart';
import '../models/admin_dispute_model.dart';
import '../models/admin_feature_flag_model.dart';
import '../models/admin_json_helpers.dart';
import '../models/admin_listing_model.dart';
import '../models/admin_moderation_model.dart';
import '../models/admin_stats_model.dart';
import '../models/admin_user_model.dart';
import '../../domain/entities/pagination_meta.dart';
import '../../../../core/error/error_handler.dart';

abstract class AdminRemoteDataSource {
  Future<AdminDashboardStatsModel> getDashboardStats();
  Future<AdminPlatformStatsModel> getPlatformStats();
  Future<Map<String, dynamic>> getPlatformMetrics();

  Future<PaginatedResult<AdminUserModel>> getUsers({int page, int limit, String? role});
  Future<AdminUserModel> getUserById(String id);
  Future<AdminUserModel> updateUser(String id, Map<String, dynamic> data);
  Future<AdminUserModel> setUserStatus(String id, {required bool isActive});

  Future<List<AdminFeatureFlagModel>> getFeatureFlags();
  Future<AdminFeatureFlagModel> getFeatureFlag(String key);
  Future<AdminFeatureFlagModel> updateFeatureFlag(String key, {bool? enabled, dynamic value});

  Future<PaginatedResult<AdminModerationModel>> getModerationQueue({int page, int limit});
  Future<PaginatedResult<AdminModerationModel>> getReports({int page, int limit, String? status});
  Future<AdminModerationModel> resolveReport(String id, {required String status, String? note});

  Future<PaginatedResult<AdminListingModel>> getListings({int page, int limit, String? status, String? city});
  Future<AdminListingModel> approveListing(String id);
  Future<AdminListingModel> rejectListing(String id, {String? reason});

  Future<PaginatedResult<AdminAuditLogModel>> getAuditLogs({int page, int limit});

  Future<Map<String, dynamic>> runExpireListings();
  Future<Map<String, dynamic>> runSendReminders();
  Future<Map<String, dynamic>> runGenerateReports();

  // Disputes
  Future<PaginatedResult<AdminDisputeModel>> getDisputes({int page, int limit, String? status});
  Future<AdminDisputeModel> getDisputeById(String id);
  Future<AdminDisputeModel> resolveDispute(String id, {required String status, String? resolution});

  // Moderation actions
  Future<AdminModerationModel> moderationAction(String type, String id, {required String action, String? reason});
}

class AdminRemoteDataSourceImpl implements AdminRemoteDataSource {
  final Dio dio;

  AdminRemoteDataSourceImpl({required this.dio});

  PaginationMeta _parseMeta(Map<String, dynamic> json) {
    final meta = normalizeMap(json['meta']);
    if (meta.isNotEmpty) {
      return PaginationMeta(
        page: intVal(meta, const ['page']),
        limit: intVal(meta, const ['limit']),
        total: intVal(meta, const ['total']),
        totalPages: intVal(meta, const ['totalPages', 'total_pages']),
      );
    }
    return PaginationMeta(
      page: intVal(json, const ['page']),
      limit: intVal(json, const ['limit']),
      total: intVal(json, const ['total']),
      totalPages: intVal(json, const ['totalPages']),
    );
  }

  Map<String, dynamic> _body(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    return <String, dynamic>{};
  }

  // ── Dashboard ──────────────────────────────────────────────────────
  @override
  Future<AdminDashboardStatsModel> getDashboardStats() async {
    try {
      final res = await dio.get('/api/admin/dashboard');
      return AdminDashboardStatsModel.fromJson(_body(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<AdminPlatformStatsModel> getPlatformStats() async {
    try {
      final res = await dio.get('/api/admin/stats');
      return AdminPlatformStatsModel.fromJson(_body(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<Map<String, dynamic>> getPlatformMetrics() async {
    final res = await dio.get('/api/metrics');
    final body = _body(res.data);
    final data = body['data'];
    return data is Map<String, dynamic> ? data : body;
  }

  // ── Users ──────────────────────────────────────────────────────────
  @override
  Future<PaginatedResult<AdminUserModel>> getUsers({int page = 1, int limit = 20, String? role}) async {
    final res = await dio.get('/api/admin/users', queryParameters: {
      'page': page,
      'limit': limit,
      if (role != null) 'role': role,
    });
    final body = _body(res.data);
    final items = unwrapList(body).map(AdminUserModel.fromJson).toList();
    return PaginatedResult(items: items, meta: _parseMeta(body));
  }

  @override
  Future<AdminUserModel> getUserById(String id) async {
    try {
      final res = await dio.get('/api/admin/users/$id');
      return AdminUserModel.fromJson(_body(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<AdminUserModel> updateUser(String id, Map<String, dynamic> data) async {
    try {
      final res = await dio.patch('/api/admin/users/$id', data: data);
      return AdminUserModel.fromJson(_body(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<AdminUserModel> setUserStatus(String id, {required bool isActive}) async {
    try {
      final res = await dio.post('/api/admin/users/$id/status', data: {'isActive': isActive});
      return AdminUserModel.fromJson(_body(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  // ── Feature flags ──────────────────────────────────────────────────
  @override
  Future<List<AdminFeatureFlagModel>> getFeatureFlags() async {
    final res = await dio.get('/api/admin/feature-flags');
    final body = _body(res.data);
    return unwrapList(body).map(AdminFeatureFlagModel.fromJson).toList();
  }

  @override
  Future<AdminFeatureFlagModel> getFeatureFlag(String key) async {
    try {
      final res = await dio.get('/api/admin/feature-flags/$key');
      return AdminFeatureFlagModel.fromJson(_body(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<AdminFeatureFlagModel> updateFeatureFlag(String key, {bool? enabled, dynamic value}) async {
    try {
      final payload = <String, dynamic>{
        if (enabled != null) 'enabled': enabled,
        if (value != null) 'value': value,
      };
      final res = await dio.patch('/api/admin/feature-flags/$key', data: payload);
      return AdminFeatureFlagModel.fromJson(_body(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  // ── Moderation ─────────────────────────────────────────────────────
  @override
  Future<PaginatedResult<AdminModerationModel>> getModerationQueue({int page = 1, int limit = 20}) async {
    final res = await dio.get('/api/admin/moderation', queryParameters: {'page': page, 'limit': limit});
    final body = _body(res.data);
    final items = unwrapList(body).map(AdminModerationModel.fromJson).toList();
    return PaginatedResult(items: items, meta: _parseMeta(body));
  }

  // ── Reports ────────────────────────────────────────────────────────
  @override
  Future<PaginatedResult<AdminModerationModel>> getReports({int page = 1, int limit = 20, String? status}) async {
    final res = await dio.get('/api/admin/reports', queryParameters: {
      'page': page,
      'limit': limit,
      if (status != null) 'status': status,
    });
    final body = _body(res.data);
    final items = unwrapList(body).map(AdminModerationModel.fromJson).toList();
    return PaginatedResult(items: items, meta: _parseMeta(body));
  }

  @override
  Future<AdminModerationModel> resolveReport(String id, {required String status, String? note}) async {
    try {
      final res = await dio.put('/api/admin/reports/$id/resolve', data: {
        'status': status,
        if (note != null) 'note': note,
      });
      return AdminModerationModel.fromJson(_body(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  // ── Listings ───────────────────────────────────────────────────────
  @override
  Future<PaginatedResult<AdminListingModel>> getListings({int page = 1, int limit = 20, String? status, String? city}) async {
    final res = await dio.get('/api/admin/listings', queryParameters: {
      'page': page,
      'limit': limit,
      if (status != null) 'status': status,
      if (city != null) 'city': city,
    });
    final body = _body(res.data);
    final items = unwrapList(body).map(AdminListingModel.fromJson).toList();
    return PaginatedResult(items: items, meta: _parseMeta(body));
  }

  @override
  Future<AdminListingModel> approveListing(String id) async {
    try {
      final res = await dio.put('/api/admin/listings/$id/approve');
      return AdminListingModel.fromJson(_body(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<AdminListingModel> rejectListing(String id, {String? reason}) async {
    try {
      final res = await dio.put('/api/admin/listings/$id/reject', data: {
        if (reason != null) 'reason': reason,
      });
      return AdminListingModel.fromJson(_body(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  // ── Audit logs ─────────────────────────────────────────────────────
  @override
  Future<PaginatedResult<AdminAuditLogModel>> getAuditLogs({int page = 1, int limit = 20}) async {
    final res = await dio.get('/api/admin/audit-logs', queryParameters: {'page': page, 'limit': limit});
    final body = _body(res.data);
    final items = unwrapList(body).map(AdminAuditLogModel.fromJson).toList();
    return PaginatedResult(items: items, meta: _parseMeta(body));
  }

  // ── Cron jobs ──────────────────────────────────────────────────────
  @override
  Future<Map<String, dynamic>> runExpireListings() async {
    final res = await dio.post('/api/internal/cron/expire-listings');
    return _body(res.data);
  }

  @override
  Future<Map<String, dynamic>> runSendReminders() async {
    final res = await dio.post('/api/internal/cron/send-reminders');
    return _body(res.data);
  }

  @override
  Future<Map<String, dynamic>> runGenerateReports() async {
    final res = await dio.post('/api/internal/cron/generate-reports');
    return _body(res.data);
  }

  // ── Disputes ───────────────────────────────────────────────────────
  @override
  Future<PaginatedResult<AdminDisputeModel>> getDisputes({int page = 1, int limit = 20, String? status}) async {
    final res = await dio.get('/api/admin/disputes', queryParameters: {
      'page': page,
      'limit': limit,
      if (status != null) 'status': status,
    });
    final body = _body(res.data);
    final items = unwrapList(body).map(AdminDisputeModel.fromJson).toList();
    return PaginatedResult(items: items, meta: _parseMeta(body));
  }

  @override
  Future<AdminDisputeModel> getDisputeById(String id) async {
    try {
      final res = await dio.get('/api/admin/disputes/$id');
      return AdminDisputeModel.fromJson(_body(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<AdminDisputeModel> resolveDispute(String id, {required String status, String? resolution}) async {
    try {
      final res = await dio.patch('/api/admin/disputes/$id', data: {
        'status': status,
        if (resolution != null) 'resolution': resolution,
      });
      return AdminDisputeModel.fromJson(_body(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  // ── Moderation actions ─────────────────────────────────────────────
  @override
  Future<AdminModerationModel> moderationAction(String type, String id, {required String action, String? reason}) async {
    try {
      final res = await dio.post('/api/admin/moderation/$type/$id', data: {
        'action': action,
        if (reason != null) 'reason': reason,
      });
      return AdminModerationModel.fromJson(_body(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }
}
