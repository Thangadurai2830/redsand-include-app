import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_audit_log_entity.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_dispute_entity.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_feature_flag_entity.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_listing_entity.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_moderation_entity.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_stats_entity.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_user_entity.dart';
import 'package:flutter_app/features/admin/domain/entities/pagination_meta.dart';
import 'package:flutter_app/features/admin/domain/repositories/admin_repository.dart';
import 'package:flutter_app/features/admin/domain/usecases/approve_listing.dart' as uc;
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
import 'package:flutter_app/features/admin/domain/usecases/moderation_action.dart' as uc;
import 'package:flutter_app/features/admin/domain/usecases/reject_listing.dart' as uc;
import 'package:flutter_app/features/admin/domain/usecases/resolve_dispute.dart' as uc;
import 'package:flutter_app/features/admin/domain/usecases/resolve_report.dart' as uc;
import 'package:flutter_app/features/admin/domain/usecases/set_user_status.dart' as uc;
import 'package:flutter_app/features/admin/domain/usecases/update_feature_flag.dart';
import 'package:flutter_app/features/admin/domain/usecases/update_user.dart' as uc;
import 'package:flutter_app/features/admin/presentation/bloc/admin_bloc.dart';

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
  title: 'Flat in Chennai',
  status: 'PENDING',
  mediaCount: 0,
  siteVisitCount: 0,
);

const _approvedListing = AdminListingEntity(
  id: 'l1',
  title: 'Flat in Chennai',
  status: 'ACTIVE',
  mediaCount: 0,
  siteVisitCount: 0,
);

const _dispute = AdminDisputeEntity(
  id: 'd1',
  type: 'listing',
  status: 'open',
  reportedBy: 'u1',
);

const _resolvedDispute = AdminDisputeEntity(
  id: 'd1',
  type: 'listing',
  status: 'resolved',
  reportedBy: 'u1',
);

const _flag = AdminFeatureFlagEntity(
  id: 'ff1',
  key: 'feat_x',
  value: true,
  enabled: true,
);

const _disabledFlag = AdminFeatureFlagEntity(
  id: 'ff1',
  key: 'feat_x',
  value: false,
  enabled: false,
);

const _moderation = AdminModerationEntity(
  id: 'm1',
  entityType: 'listing',
  entityId: 'l1',
  status: 'pending',
);

const _resolvedModeration = AdminModerationEntity(
  id: 'm1',
  entityType: 'listing',
  entityId: 'l1',
  status: 'resolved',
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

// ─── Fake AdminRepository ─────────────────────────────────────────────────────

class _FakeAdminRepo implements AdminRepository {
  // Per-method failure flags
  bool failDashboard = false;
  bool failPlatformStats = false;
  bool failUsers = false;
  bool failSetStatus = false;
  bool failUpdateUser = false;
  bool failFlags = false;
  bool failToggleFlag = false;
  bool failModQueue = false;
  bool failReports = false;
  bool failResolveReport = false;
  bool failListings = false;
  bool failApprove = false;
  bool failReject = false;
  bool failAudit = false;
  bool failDisputes = false;
  bool failDisputeById = false;
  bool failResolveDispute = false;
  bool failModAction = false;

  Either<Failure, T> _ok<T>(T v) => Right(v);
  Either<Failure, T> _err<T>() => const Left(NetworkFailure(message: 'err'));

  @override
  Future<Either<Failure, AdminDashboardStatsEntity>> getDashboardStats() async =>
      failDashboard ? _err() : _ok(_dashStats);

  @override
  Future<Either<Failure, AdminPlatformStatsEntity>> getPlatformStats() async =>
      failPlatformStats ? _err() : _ok(_platformStats);

  @override
  Future<Either<Failure, PaginatedResult<AdminUserEntity>>> getUsers(
          {int page = 1, int limit = 20, String? role}) async =>
      failUsers ? _err() : _ok(PaginatedResult(items: [_user], meta: _meta));

  @override
  Future<Either<Failure, AdminUserEntity>> getUserById(String id) async =>
      _ok(_user);

  @override
  Future<Either<Failure, AdminUserEntity>> updateUser(
          String id, Map<String, dynamic> data) async =>
      failUpdateUser ? _err() : _ok(_user);

  @override
  Future<Either<Failure, AdminUserEntity>> setUserStatus(String id,
          {required bool isActive}) async =>
      failSetStatus ? _err() : _ok(_user);

  @override
  Future<Either<Failure, List<AdminFeatureFlagEntity>>> getFeatureFlags() async =>
      failFlags ? _err() : _ok(const [_flag]);

  @override
  Future<Either<Failure, AdminFeatureFlagEntity>> getFeatureFlag(String key) async =>
      _ok(_flag);

  @override
  Future<Either<Failure, AdminFeatureFlagEntity>> updateFeatureFlag(String key,
          {bool? enabled, dynamic value}) async =>
      failToggleFlag ? _err() : _ok(_disabledFlag);

  @override
  Future<Either<Failure, PaginatedResult<AdminModerationEntity>>>
      getModerationQueue({int page = 1, int limit = 20}) async =>
          failModQueue
              ? _err()
              : _ok(const PaginatedResult(items: [_moderation], meta: _meta));

  @override
  Future<Either<Failure, PaginatedResult<AdminModerationEntity>>> getReports(
          {int page = 1, int limit = 20, String? status}) async =>
      failReports
          ? _err()
          : _ok(const PaginatedResult(items: [_moderation], meta: _meta));

  @override
  Future<Either<Failure, AdminModerationEntity>> resolveReport(String id,
          {required String status, String? note}) async =>
      failResolveReport ? _err() : _ok(_resolvedModeration);

  @override
  Future<Either<Failure, PaginatedResult<AdminListingEntity>>> getListings(
          {int page = 1, int limit = 20, String? status, String? city}) async =>
      failListings
          ? _err()
          : _ok(const PaginatedResult(items: [_listing], meta: _meta));

  @override
  Future<Either<Failure, AdminListingEntity>> approveListing(String id) async =>
      failApprove ? _err() : _ok(_approvedListing);

  @override
  Future<Either<Failure, AdminListingEntity>> rejectListing(String id,
          {String? reason}) async =>
      failReject ? _err() : _ok(_listing);

  @override
  Future<Either<Failure, PaginatedResult<AdminAuditLogEntity>>> getAuditLogs(
          {int page = 1, int limit = 20}) async =>
      failAudit
          ? _err()
          : _ok(const PaginatedResult(items: [_auditLog], meta: _meta));

  @override
  Future<Either<Failure, Map<String, dynamic>>> getPlatformMetrics() async =>
      _ok({'ok': true});

  @override
  Future<Either<Failure, Map<String, dynamic>>> runExpireListings() async =>
      _ok({'ok': true});

  @override
  Future<Either<Failure, Map<String, dynamic>>> runSendReminders() async =>
      _ok({'ok': true});

  @override
  Future<Either<Failure, Map<String, dynamic>>> runGenerateReports() async =>
      _ok({'ok': true});

  @override
  Future<Either<Failure, PaginatedResult<AdminDisputeEntity>>> getDisputes(
          {int page = 1, int limit = 20, String? status}) async =>
      failDisputes
          ? _err()
          : _ok(const PaginatedResult(items: [_dispute], meta: _meta));

  @override
  Future<Either<Failure, AdminDisputeEntity>> getDisputeById(String id) async =>
      failDisputeById ? _err() : _ok(_dispute);

  @override
  Future<Either<Failure, AdminDisputeEntity>> resolveDispute(String id,
          {required String status, String? resolution}) async =>
      failResolveDispute ? _err() : _ok(_resolvedDispute);

  @override
  Future<Either<Failure, AdminModerationEntity>> moderationAction(
          String type, String id,
          {required String action, String? reason}) async =>
      failModAction ? _err() : _ok(_resolvedModeration);
}

// ─── BLoC factory ─────────────────────────────────────────────────────────────

AdminBloc _makeBloc([_FakeAdminRepo? repo]) {
  final r = repo ?? _FakeAdminRepo();
  return AdminBloc(
    getDashboardStats: GetDashboardStats(r),
    getPlatformStats: GetPlatformStats(r),
    getAdminUsers: GetAdminUsers(r),
    setUserStatusUC: uc.SetUserStatus(r),
    updateUserUC: uc.UpdateUser(r),
    getFeatureFlags: GetFeatureFlags(r),
    updateFeatureFlag: UpdateFeatureFlag(r),
    getModerationQueue: GetModerationQueue(r),
    getReports: GetReports(r),
    resolveReportUC: uc.ResolveReport(r),
    getAdminListings: GetAdminListings(r),
    approveListingUC: uc.ApproveListing(r),
    rejectListingUC: uc.RejectListing(r),
    getAuditLogs: GetAuditLogs(r),
    getDisputes: GetDisputes(r),
    getDisputeById: GetDisputeById(r),
    resolveDisputeUC: uc.ResolveDispute(r),
    moderationActionUC: uc.ModerationAction(r),
  );
}

// ─── Tests ────────────────────────────────────────────────────────────────────

void main() {
  // ── Initial state ─────────────────────────────────────────────────────────

  test('AdminBloc initial state is AdminState()', () {
    expect(_makeBloc().state, const AdminState());
  });

  // ── LoadDashboardStats ────────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'LoadDashboardStats emits loading then success',
    build: _makeBloc,
    act: (b) => b.add(const LoadDashboardStats()),
    expect: () => [
      const AdminState(dashboardStatus: AdminStatus.loading),
      const AdminState(
          dashboardStatus: AdminStatus.success, dashboardStats: _dashStats),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'LoadDashboardStats emits failure on error',
    build: () {
      final r = _FakeAdminRepo()..failDashboard = true;
      return _makeBloc(r);
    },
    act: (b) => b.add(const LoadDashboardStats()),
    expect: () => [
      const AdminState(dashboardStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.dashboardStatus, 'status', AdminStatus.failure)
          .having((s) => s.errorMessage, 'error', isNotNull),
    ],
  );

  // ── LoadPlatformStats ─────────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'LoadPlatformStats emits loading then success',
    build: _makeBloc,
    act: (b) => b.add(const LoadPlatformStats()),
    expect: () => [
      const AdminState(platformStatsStatus: AdminStatus.loading),
      const AdminState(
          platformStatsStatus: AdminStatus.success,
          platformStats: _platformStats),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'LoadPlatformStats emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failPlatformStats = true),
    act: (b) => b.add(const LoadPlatformStats()),
    expect: () => [
      const AdminState(platformStatsStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.platformStatsStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── LoadUsers ─────────────────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'LoadUsers emits loading then success with users',
    build: _makeBloc,
    act: (b) => b.add(const LoadUsers()),
    expect: () => [
      const AdminState(usersStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.usersStatus, 'status', AdminStatus.success)
          .having((s) => s.users.length, 'count', 1)
          .having((s) => s.users.first.id, 'first id', 'u1'),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'LoadUsers with role filter emits success',
    build: _makeBloc,
    act: (b) => b.add(const LoadUsers(role: 'owner')),
    expect: () => [
      const AdminState(usersStatus: AdminStatus.loading),
      isA<AdminState>().having((s) => s.usersStatus, 'status', AdminStatus.success),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'LoadUsers emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failUsers = true),
    act: (b) => b.add(const LoadUsers()),
    expect: () => [
      const AdminState(usersStatus: AdminStatus.loading),
      isA<AdminState>().having((s) => s.usersStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── SetUserStatus ─────────────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'SetUserStatus emits userActionStatus loading then success',
    build: _makeBloc,
    act: (b) => b.add(const SetUserStatus(userId: 'u1', isActive: false)),
    expect: () => [
      const AdminState(userActionStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.userActionStatus, 'status', AdminStatus.success),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'SetUserStatus emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failSetStatus = true),
    act: (b) => b.add(const SetUserStatus(userId: 'u1', isActive: false)),
    expect: () => [
      const AdminState(userActionStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.userActionStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── UpdateUser ────────────────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'UpdateUser emits userActionStatus loading then success',
    build: _makeBloc,
    act: (b) => b.add(const UpdateUser(userId: 'u1', data: {'name': 'Bob'})),
    expect: () => [
      const AdminState(userActionStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.userActionStatus, 'status', AdminStatus.success),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'UpdateUser emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failUpdateUser = true),
    act: (b) => b.add(const UpdateUser(userId: 'u1', data: {})),
    expect: () => [
      const AdminState(userActionStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.userActionStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── LoadFeatureFlags ──────────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'LoadFeatureFlags emits loading then success with flags',
    build: _makeBloc,
    act: (b) => b.add(const LoadFeatureFlags()),
    expect: () => [
      const AdminState(featureFlagsStatus: AdminStatus.loading),
      const AdminState(
          featureFlagsStatus: AdminStatus.success, featureFlags: [_flag]),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'LoadFeatureFlags emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failFlags = true),
    act: (b) => b.add(const LoadFeatureFlags()),
    expect: () => [
      const AdminState(featureFlagsStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.featureFlagsStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── ToggleFeatureFlag ─────────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'ToggleFeatureFlag updates flag in list on success',
    build: _makeBloc,
    seed: () => const AdminState(featureFlags: [_flag]),
    act: (b) =>
        b.add(const ToggleFeatureFlag(key: 'feat_x', enabled: false)),
    expect: () => [
      isA<AdminState>()
          .having((s) => s.featureFlags.first.enabled, 'enabled', false),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'ToggleFeatureFlag emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failToggleFlag = true),
    seed: () => const AdminState(featureFlags: [_flag]),
    act: (b) =>
        b.add(const ToggleFeatureFlag(key: 'feat_x', enabled: false)),
    expect: () => [
      isA<AdminState>()
          .having((s) => s.featureFlagsStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── LoadModerationQueue ───────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'LoadModerationQueue emits loading then success',
    build: _makeBloc,
    act: (b) => b.add(const LoadModerationQueue()),
    expect: () => [
      const AdminState(moderationStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.moderationStatus, 'status', AdminStatus.success)
          .having((s) => s.moderationQueue.length, 'count', 1),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'LoadModerationQueue emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failModQueue = true),
    act: (b) => b.add(const LoadModerationQueue()),
    expect: () => [
      const AdminState(moderationStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.moderationStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── LoadReports ───────────────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'LoadReports emits loading then success',
    build: _makeBloc,
    act: (b) => b.add(const LoadReports()),
    expect: () => [
      const AdminState(reportsStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.reportsStatus, 'status', AdminStatus.success)
          .having((s) => s.reports.length, 'count', 1),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'LoadReports with status filter emits success',
    build: _makeBloc,
    act: (b) => b.add(const LoadReports(status: 'pending')),
    expect: () => [
      const AdminState(reportsStatus: AdminStatus.loading),
      isA<AdminState>().having((s) => s.reportsStatus, 'status', AdminStatus.success),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'LoadReports emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failReports = true),
    act: (b) => b.add(const LoadReports()),
    expect: () => [
      const AdminState(reportsStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.reportsStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── ResolveReport ─────────────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'ResolveReport updates report to resolved in list',
    build: _makeBloc,
    seed: () => const AdminState(reports: [_moderation]),
    act: (b) =>
        b.add(const ResolveReport(reportId: 'm1', status: 'resolved')),
    expect: () => [
      isA<AdminState>()
          .having((s) => s.reports.first.status, 'status', 'resolved'),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'ResolveReport emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failResolveReport = true),
    seed: () => const AdminState(reports: [_moderation]),
    act: (b) =>
        b.add(const ResolveReport(reportId: 'm1', status: 'resolved')),
    expect: () => [
      isA<AdminState>()
          .having((s) => s.reportsStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── LoadListings ──────────────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'LoadListings emits loading then success',
    build: _makeBloc,
    act: (b) => b.add(const LoadListings()),
    expect: () => [
      const AdminState(listingsStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.listingsStatus, 'status', AdminStatus.success)
          .having((s) => s.listings.first.id, 'listing id', 'l1'),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'LoadListings with filters emits success',
    build: _makeBloc,
    act: (b) =>
        b.add(const LoadListings(status: 'PENDING', city: 'Chennai')),
    expect: () => [
      const AdminState(listingsStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.listingsStatus, 'status', AdminStatus.success),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'LoadListings emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failListings = true),
    act: (b) => b.add(const LoadListings()),
    expect: () => [
      const AdminState(listingsStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.listingsStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── ApproveListing ────────────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'ApproveListing emits loading then success and updates listing to ACTIVE',
    build: _makeBloc,
    seed: () => const AdminState(listings: [_listing]),
    act: (b) => b.add(const ApproveListing('l1')),
    expect: () => [
      const AdminState(
          listingActionStatus: AdminStatus.loading, listings: [_listing]),
      isA<AdminState>()
          .having((s) => s.listingActionStatus, 'status', AdminStatus.success)
          .having((s) => s.listings.first.status, 'listing status', 'ACTIVE'),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'ApproveListing emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failApprove = true),
    seed: () => const AdminState(listings: [_listing]),
    act: (b) => b.add(const ApproveListing('l1')),
    expect: () => [
      const AdminState(
          listingActionStatus: AdminStatus.loading, listings: [_listing]),
      isA<AdminState>()
          .having((s) => s.listingActionStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── RejectListing ─────────────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'RejectListing emits loading then success',
    build: _makeBloc,
    seed: () => const AdminState(listings: [_listing]),
    act: (b) => b.add(const RejectListing(listingId: 'l1', reason: 'Spam')),
    expect: () => [
      const AdminState(
          listingActionStatus: AdminStatus.loading, listings: [_listing]),
      isA<AdminState>()
          .having((s) => s.listingActionStatus, 'status', AdminStatus.success),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'RejectListing emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failReject = true),
    seed: () => const AdminState(listings: [_listing]),
    act: (b) => b.add(const RejectListing(listingId: 'l1')),
    expect: () => [
      const AdminState(
          listingActionStatus: AdminStatus.loading, listings: [_listing]),
      isA<AdminState>()
          .having((s) => s.listingActionStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── LoadAuditLogs ─────────────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'LoadAuditLogs emits loading then success',
    build: _makeBloc,
    act: (b) => b.add(const LoadAuditLogs()),
    expect: () => [
      const AdminState(auditLogsStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.auditLogsStatus, 'status', AdminStatus.success)
          .having((s) => s.auditLogs.first.action, 'action', 'UPDATE'),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'LoadAuditLogs emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failAudit = true),
    act: (b) => b.add(const LoadAuditLogs()),
    expect: () => [
      const AdminState(auditLogsStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.auditLogsStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── LoadDisputes ──────────────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'LoadDisputes emits loading then success',
    build: _makeBloc,
    act: (b) => b.add(const LoadDisputes()),
    expect: () => [
      const AdminState(disputesStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.disputesStatus, 'status', AdminStatus.success)
          .having((s) => s.disputes.first.id, 'dispute id', 'd1'),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'LoadDisputes with status filter emits success',
    build: _makeBloc,
    act: (b) => b.add(const LoadDisputes(status: 'open')),
    expect: () => [
      const AdminState(disputesStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.disputesStatus, 'status', AdminStatus.success),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'LoadDisputes emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failDisputes = true),
    act: (b) => b.add(const LoadDisputes()),
    expect: () => [
      const AdminState(disputesStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.disputesStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── LoadDisputeById ───────────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'LoadDisputeById emits loading then success with selectedDispute',
    build: _makeBloc,
    act: (b) => b.add(const LoadDisputeById('d1')),
    expect: () => [
      const AdminState(disputesStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.disputesStatus, 'status', AdminStatus.success)
          .having((s) => s.selectedDispute?.id, 'selected dispute', 'd1'),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'LoadDisputeById emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failDisputeById = true),
    act: (b) => b.add(const LoadDisputeById('d1')),
    expect: () => [
      const AdminState(disputesStatus: AdminStatus.loading),
      isA<AdminState>()
          .having((s) => s.disputesStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── ResolveDispute ────────────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'ResolveDispute updates dispute to resolved and sets selectedDispute',
    build: _makeBloc,
    seed: () => const AdminState(disputes: [_dispute]),
    act: (b) =>
        b.add(const ResolveDispute(id: 'd1', status: 'resolved')),
    expect: () => [
      const AdminState(
          disputeActionStatus: AdminStatus.loading, disputes: [_dispute]),
      isA<AdminState>()
          .having((s) => s.disputeActionStatus, 'action status', AdminStatus.success)
          .having((s) => s.disputes.first.status, 'dispute status', 'resolved')
          .having((s) => s.selectedDispute?.status, 'selected', 'resolved'),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'ResolveDispute emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failResolveDispute = true),
    seed: () => const AdminState(disputes: [_dispute]),
    act: (b) =>
        b.add(const ResolveDispute(id: 'd1', status: 'resolved')),
    expect: () => [
      const AdminState(
          disputeActionStatus: AdminStatus.loading, disputes: [_dispute]),
      isA<AdminState>()
          .having((s) => s.disputeActionStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── RunModerationAction ───────────────────────────────────────────────────

  blocTest<AdminBloc, AdminState>(
    'RunModerationAction updates item in queue to resolved on success',
    build: _makeBloc,
    seed: () => const AdminState(moderationQueue: [_moderation]),
    act: (b) => b.add(const RunModerationAction(
        type: 'listing', entityId: 'm1', action: 'remove')),
    expect: () => [
      const AdminState(
          moderationActionStatus: AdminStatus.loading,
          moderationQueue: [_moderation]),
      isA<AdminState>()
          .having(
              (s) => s.moderationActionStatus, 'status', AdminStatus.success)
          .having(
              (s) => s.moderationQueue.first.status, 'item status', 'resolved'),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'RunModerationAction with reason emits success',
    build: _makeBloc,
    seed: () => const AdminState(moderationQueue: [_moderation]),
    act: (b) => b.add(const RunModerationAction(
        type: 'user', entityId: 'm1', action: 'warn', reason: 'Spam')),
    expect: () => [
      const AdminState(
          moderationActionStatus: AdminStatus.loading,
          moderationQueue: [_moderation]),
      isA<AdminState>()
          .having((s) => s.moderationActionStatus, 'status', AdminStatus.success),
    ],
  );

  blocTest<AdminBloc, AdminState>(
    'RunModerationAction emits failure on error',
    build: () => _makeBloc(_FakeAdminRepo()..failModAction = true),
    seed: () => const AdminState(moderationQueue: [_moderation]),
    act: (b) => b.add(const RunModerationAction(
        type: 'listing', entityId: 'm1', action: 'remove')),
    expect: () => [
      const AdminState(
          moderationActionStatus: AdminStatus.loading,
          moderationQueue: [_moderation]),
      isA<AdminState>()
          .having((s) => s.moderationActionStatus, 'status', AdminStatus.failure),
    ],
  );

  // ── State helpers ─────────────────────────────────────────────────────────

  test('AdminState copyWith preserves unchanged fields', () {
    const original = AdminState(
      dashboardStatus: AdminStatus.success,
      usersStatus: AdminStatus.loading,
    );
    final updated = original.copyWith(usersStatus: AdminStatus.success);
    expect(updated.dashboardStatus, AdminStatus.success);
    expect(updated.usersStatus, AdminStatus.success);
  });

  test('AdminState equality holds for default state', () {
    expect(const AdminState(), const AdminState());
  });

  test('AdminState inequality when status differs', () {
    const a = AdminState(dashboardStatus: AdminStatus.success);
    const b = AdminState(dashboardStatus: AdminStatus.loading);
    expect(a, isNot(b));
  });
}
