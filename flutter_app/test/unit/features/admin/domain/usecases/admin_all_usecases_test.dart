import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_analytics_entity.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_audit_log_entity.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_dispute_entity.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_feature_flag_entity.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_listing_entity.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_moderation_entity.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_stats_entity.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_user_entity.dart';
import 'package:flutter_app/features/admin/domain/entities/pagination_meta.dart';
import 'package:flutter_app/features/admin/domain/repositories/admin_dashboard_repository.dart';
import 'package:flutter_app/features/admin/domain/repositories/admin_repository.dart';
import 'package:flutter_app/features/admin/domain/usecases/approve_listing.dart';
import 'package:flutter_app/features/admin/domain/usecases/get_admin_analytics.dart';
import 'package:flutter_app/features/admin/domain/usecases/get_admin_listings.dart';
import 'package:flutter_app/features/admin/domain/usecases/get_admin_users.dart';
import 'package:flutter_app/features/admin/domain/usecases/get_audit_logs.dart';
import 'package:flutter_app/features/admin/domain/usecases/get_dashboard_stats.dart';
import 'package:flutter_app/features/admin/domain/usecases/get_dispute_by_id.dart';
import 'package:flutter_app/features/admin/domain/usecases/get_disputes.dart';
import 'package:flutter_app/features/admin/domain/usecases/get_feature_flags.dart';
import 'package:flutter_app/features/admin/domain/usecases/get_moderation_queue.dart';
import 'package:flutter_app/features/admin/domain/usecases/get_platform_stats.dart';
import 'package:flutter_app/features/admin/domain/usecases/get_reports.dart';
import 'package:flutter_app/features/admin/domain/usecases/moderation_action.dart';
import 'package:flutter_app/features/admin/domain/usecases/reject_listing.dart';
import 'package:flutter_app/features/admin/domain/usecases/resolve_dispute.dart';
import 'package:flutter_app/features/admin/domain/usecases/resolve_report.dart';
import 'package:flutter_app/features/admin/domain/usecases/set_user_status.dart';
import 'package:flutter_app/features/admin/domain/usecases/toggle_user_status.dart';
import 'package:flutter_app/features/admin/domain/usecases/update_feature_flag.dart';
import 'package:flutter_app/features/admin/domain/usecases/update_user.dart';

// ─── Stub data ────────────────────────────────────────────────────────────────

const _meta = PaginationMeta(page: 1, limit: 20, total: 1, totalPages: 1);

final _user = AdminUserEntity(
  id: 'u1',
  name: 'Alice',
  email: 'alice@test.com',
  role: 'admin',
  isActive: true,
  createdAt: DateTime(2024),
);

const _listing = AdminListingEntity(
  id: 'l1',
  title: 'Test Listing',
  status: 'PENDING',
  mediaCount: 0,
  siteVisitCount: 0,
);

const _dispute = AdminDisputeEntity(
  id: 'd1',
  type: 'listing',
  status: 'open',
  reportedBy: 'u1',
);

const _flag = AdminFeatureFlagEntity(
  id: 'ff1',
  key: 'feat_x',
  value: true,
  enabled: true,
);

const _moderation = AdminModerationEntity(
  id: 'm1',
  entityType: 'listing',
  entityId: 'l1',
  status: 'pending',
);

const _auditLog = AdminAuditLogEntity(
  id: 'al1',
  action: 'UPDATE',
  entityType: 'user',
  entityId: 'u1',
);

const _dashStats = AdminDashboardStatsEntity(
  totalUsers: 50,
  activeUsers: 40,
  totalListings: 100,
  pendingListings: 5,
  activeListings: 90,
  pendingModeration: 3,
);

const _platformStats = AdminPlatformStatsEntity(
  usersByRole: [],
  listingsByStatus: [],
  listingsByPurpose: [],
);

const _analytics = AdminAnalyticsEntity(
  totalUsers: 50,
  totalListings: 100,
  pendingListings: 5,
  flaggedListings: 2,
  totalInquiries: 200,
  activeUsers: 40,
);

// ─── Fake AdminRepository ──────────────────────────────────────────────────────

class _FakeAdminRepo implements AdminRepository {
  bool fail = false;

  Either<Failure, T> _result<T>(T value) =>
      fail ? Left<Failure, T>(const NetworkFailure()) : Right(value);

  @override
  Future<Either<Failure, AdminDashboardStatsEntity>> getDashboardStats() async =>
      _result(_dashStats);

  @override
  Future<Either<Failure, AdminPlatformStatsEntity>> getPlatformStats() async =>
      _result(_platformStats);

  @override
  Future<Either<Failure, PaginatedResult<AdminUserEntity>>> getUsers(
          {int page = 1, int limit = 20, String? role}) async =>
      _result(PaginatedResult(items: [_user], meta: _meta));

  @override
  Future<Either<Failure, AdminUserEntity>> getUserById(String id) async =>
      _result(_user);

  @override
  Future<Either<Failure, AdminUserEntity>> updateUser(
          String id, Map<String, dynamic> data) async =>
      _result(_user);

  @override
  Future<Either<Failure, AdminUserEntity>> setUserStatus(String id,
          {required bool isActive}) async =>
      _result(_user);

  @override
  Future<Either<Failure, List<AdminFeatureFlagEntity>>> getFeatureFlags() async =>
      _result([_flag]);

  @override
  Future<Either<Failure, AdminFeatureFlagEntity>> getFeatureFlag(String key) async =>
      _result(_flag);

  @override
  Future<Either<Failure, AdminFeatureFlagEntity>> updateFeatureFlag(String key,
          {bool? enabled, dynamic value}) async =>
      _result(_flag);

  @override
  Future<Either<Failure, PaginatedResult<AdminModerationEntity>>> getModerationQueue(
          {int page = 1, int limit = 20}) async =>
      _result(const PaginatedResult(items: [_moderation], meta: _meta));

  @override
  Future<Either<Failure, PaginatedResult<AdminModerationEntity>>> getReports(
          {int page = 1, int limit = 20, String? status}) async =>
      _result(const PaginatedResult(items: [_moderation], meta: _meta));

  @override
  Future<Either<Failure, AdminModerationEntity>> resolveReport(String id,
          {required String status, String? note}) async =>
      _result(_moderation);

  @override
  Future<Either<Failure, PaginatedResult<AdminListingEntity>>> getListings(
          {int page = 1, int limit = 20, String? status, String? city}) async =>
      _result(const PaginatedResult(items: [_listing], meta: _meta));

  @override
  Future<Either<Failure, AdminListingEntity>> approveListing(String id) async =>
      _result(_listing);

  @override
  Future<Either<Failure, AdminListingEntity>> rejectListing(String id,
          {String? reason}) async =>
      _result(_listing);

  @override
  Future<Either<Failure, PaginatedResult<AdminAuditLogEntity>>> getAuditLogs(
          {int page = 1, int limit = 20}) async =>
      _result(const PaginatedResult(items: [_auditLog], meta: _meta));

  @override
  Future<Either<Failure, Map<String, dynamic>>> getPlatformMetrics() async =>
      _result({'ok': true});

  @override
  Future<Either<Failure, Map<String, dynamic>>> runExpireListings() async =>
      _result({'ok': true});

  @override
  Future<Either<Failure, Map<String, dynamic>>> runSendReminders() async =>
      _result({'ok': true});

  @override
  Future<Either<Failure, Map<String, dynamic>>> runGenerateReports() async =>
      _result({'ok': true});

  @override
  Future<Either<Failure, PaginatedResult<AdminDisputeEntity>>> getDisputes(
          {int page = 1, int limit = 20, String? status}) async =>
      _result(const PaginatedResult(items: [_dispute], meta: _meta));

  @override
  Future<Either<Failure, AdminDisputeEntity>> getDisputeById(String id) async =>
      _result(_dispute);

  @override
  Future<Either<Failure, AdminDisputeEntity>> resolveDispute(String id,
          {required String status, String? resolution}) async =>
      _result(_dispute);

  @override
  Future<Either<Failure, AdminModerationEntity>> moderationAction(
          String type, String id,
          {required String action, String? reason}) async =>
      _result(_moderation);
}

// ─── Fake AdminDashboardRepository ────────────────────────────────────────────

class _FakeDashboardRepo implements AdminDashboardRepository {
  bool fail = false;

  Either<Failure, T> _result<T>(T value) =>
      fail ? Left<Failure, T>(const NetworkFailure()) : Right(value);

  @override
  Future<Either<Failure, List<AdminUserEntity>>> getUsers() async =>
      _result([_user]);

  @override
  Future<Either<Failure, AdminAnalyticsEntity>> getAnalytics() async =>
      _result(_analytics);

  @override
  Future<Either<Failure, void>> toggleUserStatus(String userId, bool isActive) async =>
      _result(null);
}

// ─── Tests ───────────────────────────────────────────────────────────────────

void main() {
  late _FakeAdminRepo repo;
  late _FakeDashboardRepo dashRepo;

  setUp(() {
    repo = _FakeAdminRepo();
    dashRepo = _FakeDashboardRepo();
  });

  // ── GetDashboardStats ─────────────────────────────────────────────────────

  group('GetDashboardStats', () {
    test('returns Right with stats', () async {
      final result = await GetDashboardStats(repo)(const NoParams());
      expect(result, const Right(_dashStats));
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await GetDashboardStats(repo)(const NoParams());
      expect(result.isLeft(), isTrue);
    });
  });

  // ── GetPlatformStats ──────────────────────────────────────────────────────

  group('GetPlatformStats', () {
    test('returns Right with platform stats', () async {
      final result = await GetPlatformStats(repo)(const NoParams());
      expect(result, const Right(_platformStats));
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await GetPlatformStats(repo)(const NoParams());
      expect(result.isLeft(), isTrue);
    });
  });

  // ── GetAdminAnalytics ─────────────────────────────────────────────────────

  group('GetAdminAnalytics', () {
    test('returns Right with analytics', () async {
      final result = await GetAdminAnalytics(dashRepo)(const NoParams());
      expect(result, const Right(_analytics));
    });

    test('returns Left on failure', () async {
      dashRepo.fail = true;
      final result = await GetAdminAnalytics(dashRepo)(const NoParams());
      expect(result.isLeft(), isTrue);
    });
  });

  // ── GetAdminUsers ─────────────────────────────────────────────────────────

  group('GetAdminUsers', () {
    test('returns Right with paginated users', () async {
      final result = await GetAdminUsers(repo)(
          const GetAdminUsersParams(page: 1, limit: 20));
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (r) => expect(r.items.first.id, 'u1'));
    });

    test('passes role filter param', () async {
      final result = await GetAdminUsers(repo)(
          const GetAdminUsersParams(page: 1, limit: 10, role: 'owner'));
      expect(result.isRight(), isTrue);
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await GetAdminUsers(repo)(
          const GetAdminUsersParams());
      expect(result.isLeft(), isTrue);
    });
  });

  // ── ToggleUserStatus (uses AdminDashboardRepository) ──────────────────────

  group('ToggleUserStatus', () {
    test('returns Right(void) when activating user', () async {
      final result = await ToggleUserStatus(dashRepo).call('u1', isActive: true);
      expect(result.isRight(), isTrue);
    });

    test('returns Right(void) when deactivating user', () async {
      final result = await ToggleUserStatus(dashRepo).call('u1', isActive: false);
      expect(result.isRight(), isTrue);
    });

    test('returns Left on failure', () async {
      dashRepo.fail = true;
      final result = await ToggleUserStatus(dashRepo).call('u1', isActive: true);
      expect(result.isLeft(), isTrue);
    });
  });

  // ── SetUserStatus (uses AdminRepository) ──────────────────────────────────

  group('SetUserStatus', () {
    test('returns Right with user when activating', () async {
      final result = await SetUserStatus(repo)(
          const SetUserStatusParams(id: 'u1', isActive: true));
      expect(result.isRight(), isTrue);
    });

    test('returns Right with user when deactivating', () async {
      final result = await SetUserStatus(repo)(
          const SetUserStatusParams(id: 'u1', isActive: false));
      expect(result.isRight(), isTrue);
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await SetUserStatus(repo)(
          const SetUserStatusParams(id: 'u1', isActive: true));
      expect(result.isLeft(), isTrue);
    });
  });

  // ── UpdateUser ────────────────────────────────────────────────────────────

  group('UpdateUser', () {
    test('returns Right with updated user', () async {
      final result = await UpdateUser(repo)(
          const UpdateUserParams(id: 'u1', data: {'name': 'Bob'}));
      expect(result.isRight(), isTrue);
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await UpdateUser(repo)(
          const UpdateUserParams(id: 'u1', data: {}));
      expect(result.isLeft(), isTrue);
    });
  });

  // ── GetFeatureFlags ───────────────────────────────────────────────────────

  group('GetFeatureFlags', () {
    test('returns Right with list of flags', () async {
      final result = await GetFeatureFlags(repo)(const NoParams());
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (flags) => expect(flags.first.key, 'feat_x'));
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await GetFeatureFlags(repo)(const NoParams());
      expect(result.isLeft(), isTrue);
    });
  });

  // ── UpdateFeatureFlag ─────────────────────────────────────────────────────

  group('UpdateFeatureFlag', () {
    test('returns Right when enabling flag', () async {
      final result = await UpdateFeatureFlag(repo)(
          const UpdateFeatureFlagParams(key: 'feat_x', enabled: true));
      expect(result.isRight(), isTrue);
    });

    test('returns Right when disabling flag with value', () async {
      final result = await UpdateFeatureFlag(repo)(
          const UpdateFeatureFlagParams(key: 'feat_x', enabled: false, value: 'beta'));
      expect(result.isRight(), isTrue);
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await UpdateFeatureFlag(repo)(
          const UpdateFeatureFlagParams(key: 'feat_x'));
      expect(result.isLeft(), isTrue);
    });
  });

  // ── GetAdminListings ──────────────────────────────────────────────────────

  group('GetAdminListings', () {
    test('returns Right with paginated listings', () async {
      final result = await GetAdminListings(repo)(
          const GetAdminListingsParams());
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (r) => expect(r.items.first.id, 'l1'));
    });

    test('passes status and city filters', () async {
      final result = await GetAdminListings(repo)(
          const GetAdminListingsParams(status: 'ACTIVE', city: 'Chennai'));
      expect(result.isRight(), isTrue);
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await GetAdminListings(repo)(
          const GetAdminListingsParams());
      expect(result.isLeft(), isTrue);
    });
  });

  // ── ApproveListing ────────────────────────────────────────────────────────

  group('ApproveListing', () {
    test('returns Right with listing on success', () async {
      final result = await ApproveListing(repo)(const ApproveListingParams('l1'));
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (l) => expect(l.id, 'l1'));
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await ApproveListing(repo)(const ApproveListingParams('l1'));
      expect(result.isLeft(), isTrue);
    });
  });

  // ── RejectListing ─────────────────────────────────────────────────────────

  group('RejectListing', () {
    test('returns Right on success without reason', () async {
      final result = await RejectListing(repo)(
          const RejectListingParams(id: 'l1'));
      expect(result.isRight(), isTrue);
    });

    test('returns Right on success with reason', () async {
      final result = await RejectListing(repo)(
          const RejectListingParams(id: 'l1', reason: 'Spam'));
      expect(result.isRight(), isTrue);
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await RejectListing(repo)(
          const RejectListingParams(id: 'l1'));
      expect(result.isLeft(), isTrue);
    });
  });

  // ── GetModerationQueue ────────────────────────────────────────────────────

  group('GetModerationQueue', () {
    test('returns Right with moderation items', () async {
      final result = await GetModerationQueue(repo)(
          const GetModerationQueueParams());
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (r) => expect(r.items.first.entityType, 'listing'));
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await GetModerationQueue(repo)(
          const GetModerationQueueParams());
      expect(result.isLeft(), isTrue);
    });
  });

  // ── GetReports ────────────────────────────────────────────────────────────

  group('GetReports', () {
    test('returns Right with reports', () async {
      final result = await GetReports(repo)(const GetReportsParams());
      expect(result.isRight(), isTrue);
    });

    test('passes status filter', () async {
      final result = await GetReports(repo)(
          const GetReportsParams(status: 'pending'));
      expect(result.isRight(), isTrue);
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await GetReports(repo)(const GetReportsParams());
      expect(result.isLeft(), isTrue);
    });
  });

  // ── ResolveReport ─────────────────────────────────────────────────────────

  group('ResolveReport', () {
    test('returns Right on success', () async {
      final result = await ResolveReport(repo)(
          const ResolveReportParams(id: 'm1', status: 'resolved'));
      expect(result.isRight(), isTrue);
    });

    test('returns Right with optional note', () async {
      final result = await ResolveReport(repo)(
          const ResolveReportParams(id: 'm1', status: 'resolved', note: 'Spam confirmed'));
      expect(result.isRight(), isTrue);
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await ResolveReport(repo)(
          const ResolveReportParams(id: 'm1', status: 'resolved'));
      expect(result.isLeft(), isTrue);
    });
  });

  // ── GetAuditLogs ──────────────────────────────────────────────────────────

  group('GetAuditLogs', () {
    test('returns Right with audit logs', () async {
      final result = await GetAuditLogs(repo)(const GetAuditLogsParams());
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (r) => expect(r.items.first.action, 'UPDATE'));
    });

    test('respects page/limit params', () async {
      final result = await GetAuditLogs(repo)(
          const GetAuditLogsParams(page: 2, limit: 50));
      expect(result.isRight(), isTrue);
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await GetAuditLogs(repo)(const GetAuditLogsParams());
      expect(result.isLeft(), isTrue);
    });
  });

  // ── GetDisputes ───────────────────────────────────────────────────────────

  group('GetDisputes', () {
    test('returns Right with disputes', () async {
      final result = await GetDisputes(repo)(const GetDisputesParams());
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (r) => expect(r.items.first.type, 'listing'));
    });

    test('passes status filter', () async {
      final result = await GetDisputes(repo)(
          const GetDisputesParams(status: 'open'));
      expect(result.isRight(), isTrue);
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await GetDisputes(repo)(const GetDisputesParams());
      expect(result.isLeft(), isTrue);
    });
  });

  // ── GetDisputeById ────────────────────────────────────────────────────────

  group('GetDisputeById', () {
    test('returns Right with dispute', () async {
      final result = await GetDisputeById(
          _FakeAdminRepo()).call(const GetDisputeByIdParams('d1'));
      expect(result.isRight(), isTrue);
      result.fold((_) {}, (d) => expect(d.id, 'd1'));
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await GetDisputeById(repo)(const GetDisputeByIdParams('d1'));
      expect(result.isLeft(), isTrue);
    });
  });

  // ── ResolveDispute ────────────────────────────────────────────────────────

  group('ResolveDispute', () {
    test('returns Right on success without resolution text', () async {
      final result = await ResolveDispute(
          _FakeAdminRepo()).call(const ResolveDisputeParams(id: 'd1', status: 'resolved'));
      expect(result.isRight(), isTrue);
    });

    test('returns Right with resolution text', () async {
      final result = await ResolveDispute(repo)(
          const ResolveDisputeParams(id: 'd1', status: 'dismissed', resolution: 'No issue found'));
      expect(result.isRight(), isTrue);
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await ResolveDispute(repo)(
          const ResolveDisputeParams(id: 'd1', status: 'resolved'));
      expect(result.isLeft(), isTrue);
    });
  });

  // ── ModerationAction ──────────────────────────────────────────────────────

  group('ModerationAction', () {
    test('returns Right on remove action', () async {
      final result = await ModerationAction(repo)(
          const ModerationActionParams(type: 'listing', id: 'l1', action: 'remove'));
      expect(result.isRight(), isTrue);
    });

    test('returns Right on warn action with reason', () async {
      final result = await ModerationAction(repo)(
          const ModerationActionParams(type: 'user', id: 'u1', action: 'warn', reason: 'Spam'));
      expect(result.isRight(), isTrue);
    });

    test('returns Left on failure', () async {
      repo.fail = true;
      final result = await ModerationAction(repo)(
          const ModerationActionParams(type: 'listing', id: 'l1', action: 'remove'));
      expect(result.isLeft(), isTrue);
    });
  });

  // ── Params equality ───────────────────────────────────────────────────────

  group('Params equality (Equatable)', () {
    test('GetAdminUsersParams equal when same values', () {
      const a = GetAdminUsersParams(page: 1, limit: 20, role: 'admin');
      const b = GetAdminUsersParams(page: 1, limit: 20, role: 'admin');
      expect(a, b);
    });

    test('GetAdminUsersParams not equal when different role', () {
      const a = GetAdminUsersParams(role: 'admin');
      const b = GetAdminUsersParams(role: 'owner');
      expect(a, isNot(b));
    });

    test('ApproveListingParams equal when same id', () {
      expect(const ApproveListingParams('l1'), const ApproveListingParams('l1'));
    });

    test('RejectListingParams not equal when different reason', () {
      const a = RejectListingParams(id: 'l1', reason: 'Spam');
      const b = RejectListingParams(id: 'l1');
      expect(a, isNot(b));
    });

    test('ModerationActionParams equal when same values', () {
      const a = ModerationActionParams(type: 'listing', id: 'l1', action: 'remove');
      const b = ModerationActionParams(type: 'listing', id: 'l1', action: 'remove');
      expect(a, b);
    });

    test('ResolveDisputeParams equal when same values', () {
      const a = ResolveDisputeParams(id: 'd1', status: 'resolved');
      const b = ResolveDisputeParams(id: 'd1', status: 'resolved');
      expect(a, b);
    });
  });
}
