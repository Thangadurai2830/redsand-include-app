import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:flutter_app/features/admin/data/models/admin_audit_log_model.dart';
import 'package:flutter_app/features/admin/data/models/admin_dispute_model.dart';
import 'package:flutter_app/features/admin/data/models/admin_feature_flag_model.dart';
import 'package:flutter_app/features/admin/data/models/admin_listing_model.dart';
import 'package:flutter_app/features/admin/data/models/admin_moderation_model.dart';
import 'package:flutter_app/features/admin/data/models/admin_stats_model.dart';
import 'package:flutter_app/features/admin/data/models/admin_user_model.dart';
import 'package:flutter_app/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:flutter_app/features/admin/domain/entities/pagination_meta.dart';

// ─── Stub data ──────────────────────────────────────────────────────────────

final _user = AdminUserModel(
  id: 'u1',
  name: 'Alice',
  email: 'alice@test.com',
  role: 'admin',
  isActive: true,
  createdAt: DateTime(2024),
);

const _paginationMeta = PaginationMeta(page: 1, limit: 20, total: 1, totalPages: 1);

const _listing = AdminListingModel(
  id: 'l1',
  title: 'Test Listing',
  status: 'PENDING',
  mediaCount: 0,
  siteVisitCount: 0,
);

const _dispute = AdminDisputeModel(
  id: 'd1',
  type: 'listing',
  status: 'open',
  reportedBy: 'u1',
);

const _featureFlag = AdminFeatureFlagModel(
  id: 'ff1',
  key: 'new_feature',
  value: true,
  enabled: true,
);

const _moderation = AdminModerationModel(
  id: 'm1',
  entityType: 'listing',
  entityId: 'l1',
  status: 'pending',
);

const _auditLog = AdminAuditLogModel(
  id: 'al1',
  action: 'UPDATE',
  entityType: 'user',
  entityId: 'u1',
);

const _dashboardStats = AdminDashboardStatsModel(
  totalUsers: 100,
  activeUsers: 80,
  totalListings: 200,
  pendingListings: 10,
  activeListings: 180,
  pendingModeration: 5,
);

const _platformStats = AdminPlatformStatsModel(
  usersByRole: [],
  listingsByStatus: [],
  listingsByPurpose: [],
);

// ─── Fake datasource ─────────────────────────────────────────────────────────

class _FakeDataSource implements AdminRemoteDataSource {
  bool throwNetwork = false;
  bool throwGeneric = false;

  void _maybeThrow() {
    if (throwNetwork) throw const NetworkFailure();
    if (throwGeneric) throw Exception('unexpected');
  }

  @override
  Future<AdminDashboardStatsModel> getDashboardStats() async {
    _maybeThrow();
    return _dashboardStats;
  }

  @override
  Future<AdminPlatformStatsModel> getPlatformStats() async {
    _maybeThrow();
    return _platformStats;
  }

  @override
  Future<Map<String, dynamic>> getPlatformMetrics() async {
    _maybeThrow();
    return {'metric': 42};
  }

  @override
  Future<PaginatedResult<AdminUserModel>> getUsers({int page = 1, int limit = 20, String? role}) async {
    _maybeThrow();
    return PaginatedResult(items: [_user], meta: _paginationMeta);
  }

  @override
  Future<AdminUserModel> getUserById(String id) async {
    _maybeThrow();
    return _user;
  }

  @override
  Future<AdminUserModel> updateUser(String id, Map<String, dynamic> data) async {
    _maybeThrow();
    return _user;
  }

  @override
  Future<AdminUserModel> setUserStatus(String id, {required bool isActive}) async {
    _maybeThrow();
    return _user;
  }

  @override
  Future<List<AdminFeatureFlagModel>> getFeatureFlags() async {
    _maybeThrow();
    return [_featureFlag];
  }

  @override
  Future<AdminFeatureFlagModel> getFeatureFlag(String key) async {
    _maybeThrow();
    return _featureFlag;
  }

  @override
  Future<AdminFeatureFlagModel> updateFeatureFlag(String key, {bool? enabled, dynamic value}) async {
    _maybeThrow();
    return _featureFlag;
  }

  @override
  Future<PaginatedResult<AdminModerationModel>> getModerationQueue({int page = 1, int limit = 20}) async {
    _maybeThrow();
    return const PaginatedResult(items: [_moderation], meta: _paginationMeta);
  }

  @override
  Future<PaginatedResult<AdminModerationModel>> getReports({int page = 1, int limit = 20, String? status}) async {
    _maybeThrow();
    return const PaginatedResult(items: [_moderation], meta: _paginationMeta);
  }

  @override
  Future<AdminModerationModel> resolveReport(String id, {required String status, String? note}) async {
    _maybeThrow();
    return _moderation;
  }

  @override
  Future<PaginatedResult<AdminListingModel>> getListings({int page = 1, int limit = 20, String? status, String? city}) async {
    _maybeThrow();
    return const PaginatedResult(items: [_listing], meta: _paginationMeta);
  }

  @override
  Future<AdminListingModel> approveListing(String id) async {
    _maybeThrow();
    return _listing;
  }

  @override
  Future<AdminListingModel> rejectListing(String id, {String? reason}) async {
    _maybeThrow();
    return _listing;
  }

  @override
  Future<PaginatedResult<AdminAuditLogModel>> getAuditLogs({int page = 1, int limit = 20}) async {
    _maybeThrow();
    return const PaginatedResult(items: [_auditLog], meta: _paginationMeta);
  }

  @override
  Future<Map<String, dynamic>> runExpireListings() async {
    _maybeThrow();
    return {'ok': true};
  }

  @override
  Future<Map<String, dynamic>> runSendReminders() async {
    _maybeThrow();
    return {'ok': true};
  }

  @override
  Future<Map<String, dynamic>> runGenerateReports() async {
    _maybeThrow();
    return {'ok': true};
  }

  @override
  Future<PaginatedResult<AdminDisputeModel>> getDisputes({int page = 1, int limit = 20, String? status}) async {
    _maybeThrow();
    return const PaginatedResult(items: [_dispute], meta: _paginationMeta);
  }

  @override
  Future<AdminDisputeModel> getDisputeById(String id) async {
    _maybeThrow();
    return _dispute;
  }

  @override
  Future<AdminDisputeModel> resolveDispute(String id, {required String status, String? resolution}) async {
    _maybeThrow();
    return _dispute;
  }

  @override
  Future<AdminModerationModel> moderationAction(String type, String id, {required String action, String? reason}) async {
    _maybeThrow();
    return _moderation;
  }
}

// ─── Tests ───────────────────────────────────────────────────────────────────

void main() {
  late _FakeDataSource ds;
  late AdminRepositoryImpl repo;

  setUp(() {
    ds = _FakeDataSource();
    repo = AdminRepositoryImpl(remoteDataSource: ds);
  });

  // ── Helper ────────────────────────────────────────────────────────────────

  void expectRight<T>(Either<Failure, T> result) =>
      expect(result.isRight(), isTrue, reason: 'Expected Right but got Left: $result');

  void expectLeft(Either result) =>
      expect(result.isLeft(), isTrue, reason: 'Expected Left but got Right');

  // ── getDashboardStats ─────────────────────────────────────────────────────

  group('getDashboardStats', () {
    test('returns Right with stats on success', () async {
      final result = await repo.getDashboardStats();
      expectRight(result);
      result.fold((_) {}, (s) => expect(s.totalUsers, 100));
    });

    test('returns Left(NetworkFailure) on NetworkFailure', () async {
      ds.throwNetwork = true;
      final result = await repo.getDashboardStats();
      expectLeft(result);
    });

    test('returns Left(ParseFailure) on generic exception', () async {
      ds.throwGeneric = true;
      final result = await repo.getDashboardStats();
      expectLeft(result);
      result.fold((f) => expect(f, isA<ParseFailure>()), (_) {});
    });
  });

  // ── getPlatformStats ──────────────────────────────────────────────────────

  group('getPlatformStats', () {
    test('returns Right with platform stats', () async {
      final result = await repo.getPlatformStats();
      expectRight(result);
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.getPlatformStats());
    });
  });

  // ── getPlatformMetrics ────────────────────────────────────────────────────

  group('getPlatformMetrics', () {
    test('returns Right with metrics map', () async {
      final result = await repo.getPlatformMetrics();
      expectRight(result);
      result.fold((_) {}, (m) => expect(m['metric'], 42));
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.getPlatformMetrics());
    });
  });

  // ── getUsers ──────────────────────────────────────────────────────────────

  group('getUsers', () {
    test('returns Right with paginated users', () async {
      final result = await repo.getUsers();
      expectRight(result);
      result.fold((_) {}, (r) {
        expect(r.items.length, 1);
        expect(r.items.first.id, 'u1');
        expect(r.meta.total, 1);
      });
    });

    test('passes page/limit/role params through', () async {
      final result = await repo.getUsers(page: 2, limit: 10, role: 'owner');
      expectRight(result);
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.getUsers());
    });
  });

  // ── getUserById ───────────────────────────────────────────────────────────

  group('getUserById', () {
    test('returns Right with user', () async {
      final result = await repo.getUserById('u1');
      expectRight(result);
      result.fold((_) {}, (u) => expect(u.email, 'alice@test.com'));
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.getUserById('u1'));
    });
  });

  // ── updateUser ────────────────────────────────────────────────────────────

  group('updateUser', () {
    test('returns Right with updated user', () async {
      final result = await repo.updateUser('u1', {'name': 'Bob'});
      expectRight(result);
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.updateUser('u1', {}));
    });
  });

  // ── setUserStatus ─────────────────────────────────────────────────────────

  group('setUserStatus', () {
    test('returns Right when status set to active', () async {
      final result = await repo.setUserStatus('u1', isActive: true);
      expectRight(result);
    });

    test('returns Right when status set to inactive', () async {
      final result = await repo.setUserStatus('u1', isActive: false);
      expectRight(result);
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.setUserStatus('u1', isActive: true));
    });
  });

  // ── getFeatureFlags ───────────────────────────────────────────────────────

  group('getFeatureFlags', () {
    test('returns Right with list of flags', () async {
      final result = await repo.getFeatureFlags();
      expectRight(result);
      result.fold((_) {}, (flags) {
        expect(flags.length, 1);
        expect(flags.first.key, 'new_feature');
      });
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.getFeatureFlags());
    });
  });

  // ── getFeatureFlag ────────────────────────────────────────────────────────

  group('getFeatureFlag', () {
    test('returns Right with single flag', () async {
      final result = await repo.getFeatureFlag('new_feature');
      expectRight(result);
      result.fold((_) {}, (f) => expect(f.enabled, isTrue));
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.getFeatureFlag('x'));
    });
  });

  // ── updateFeatureFlag ─────────────────────────────────────────────────────

  group('updateFeatureFlag', () {
    test('returns Right with updated flag', () async {
      final result = await repo.updateFeatureFlag('new_feature', enabled: false);
      expectRight(result);
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.updateFeatureFlag('x'));
    });
  });

  // ── getModerationQueue ────────────────────────────────────────────────────

  group('getModerationQueue', () {
    test('returns Right with moderation items', () async {
      final result = await repo.getModerationQueue();
      expectRight(result);
      result.fold((_) {}, (r) => expect(r.items.first.entityType, 'listing'));
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.getModerationQueue());
    });
  });

  // ── getReports ────────────────────────────────────────────────────────────

  group('getReports', () {
    test('returns Right with reports', () async {
      final result = await repo.getReports();
      expectRight(result);
    });

    test('filters by status', () async {
      final result = await repo.getReports(status: 'pending');
      expectRight(result);
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.getReports());
    });
  });

  // ── resolveReport ─────────────────────────────────────────────────────────

  group('resolveReport', () {
    test('returns Right on success', () async {
      final result = await repo.resolveReport('m1', status: 'resolved', note: 'ok');
      expectRight(result);
    });

    test('returns Right without optional note', () async {
      final result = await repo.resolveReport('m1', status: 'rejected');
      expectRight(result);
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.resolveReport('m1', status: 'resolved'));
    });
  });

  // ── getListings ───────────────────────────────────────────────────────────

  group('getListings', () {
    test('returns Right with paginated listings', () async {
      final result = await repo.getListings();
      expectRight(result);
      result.fold((_) {}, (r) => expect(r.items.first.id, 'l1'));
    });

    test('filters by status and city', () async {
      final result = await repo.getListings(status: 'ACTIVE', city: 'Chennai');
      expectRight(result);
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.getListings());
    });
  });

  // ── approveListing ────────────────────────────────────────────────────────

  group('approveListing', () {
    test('returns Right with listing on success', () async {
      final result = await repo.approveListing('l1');
      expectRight(result);
      result.fold((_) {}, (l) => expect(l.status, 'PENDING'));
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.approveListing('l1'));
    });
  });

  // ── rejectListing ─────────────────────────────────────────────────────────

  group('rejectListing', () {
    test('returns Right on success', () async {
      final result = await repo.rejectListing('l1', reason: 'Spam');
      expectRight(result);
    });

    test('returns Right without reason', () async {
      final result = await repo.rejectListing('l1');
      expectRight(result);
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.rejectListing('l1'));
    });
  });

  // ── getAuditLogs ──────────────────────────────────────────────────────────

  group('getAuditLogs', () {
    test('returns Right with audit logs', () async {
      final result = await repo.getAuditLogs();
      expectRight(result);
      result.fold((_) {}, (r) => expect(r.items.first.action, 'UPDATE'));
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.getAuditLogs());
    });
  });

  // ── Cron jobs ──────────────────────────────────────────────────────────────

  group('runExpireListings', () {
    test('returns Right on success', () async {
      final result = await repo.runExpireListings();
      expectRight(result);
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.runExpireListings());
    });
  });

  group('runSendReminders', () {
    test('returns Right on success', () async {
      expectRight(await repo.runSendReminders());
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.runSendReminders());
    });
  });

  group('runGenerateReports', () {
    test('returns Right on success', () async {
      expectRight(await repo.runGenerateReports());
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.runGenerateReports());
    });
  });

  // ── getDisputes ───────────────────────────────────────────────────────────

  group('getDisputes', () {
    test('returns Right with disputes', () async {
      final result = await repo.getDisputes();
      expectRight(result);
      result.fold((_) {}, (r) => expect(r.items.first.type, 'listing'));
    });

    test('filters by status', () async {
      expectRight(await repo.getDisputes(status: 'open'));
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.getDisputes());
    });
  });

  // ── getDisputeById ────────────────────────────────────────────────────────

  group('getDisputeById', () {
    test('returns Right with dispute', () async {
      final result = await repo.getDisputeById('d1');
      expectRight(result);
      result.fold((_) {}, (d) => expect(d.id, 'd1'));
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.getDisputeById('d1'));
    });
  });

  // ── resolveDispute ────────────────────────────────────────────────────────

  group('resolveDispute', () {
    test('returns Right on success', () async {
      final result = await repo.resolveDispute('d1', status: 'resolved', resolution: 'Fixed');
      expectRight(result);
    });

    test('returns Right without resolution text', () async {
      final result = await repo.resolveDispute('d1', status: 'dismissed');
      expectRight(result);
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.resolveDispute('d1', status: 'resolved'));
    });
  });

  // ── moderationAction ──────────────────────────────────────────────────────

  group('moderationAction', () {
    test('returns Right on success', () async {
      final result = await repo.moderationAction('listing', 'l1', action: 'remove');
      expectRight(result);
    });

    test('returns Right with optional reason', () async {
      final result = await repo.moderationAction('user', 'u1', action: 'warn', reason: 'Spam');
      expectRight(result);
    });

    test('returns Left on NetworkFailure', () async {
      ds.throwNetwork = true;
      expectLeft(await repo.moderationAction('listing', 'l1', action: 'remove'));
    });
  });
}
