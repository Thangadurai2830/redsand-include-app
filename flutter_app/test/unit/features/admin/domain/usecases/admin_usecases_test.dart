import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';

import 'package:flutter_app/core/usecases/usecase.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_analytics_entity.dart';
import 'package:flutter_app/features/admin/domain/entities/admin_user_entity.dart';
import 'package:flutter_app/features/admin/domain/repositories/admin_dashboard_repository.dart';
import 'package:flutter_app/features/admin/domain/usecases/get_admin_analytics.dart';

import 'package:flutter_app/features/admin/domain/usecases/toggle_user_status.dart';

class _FakeAdminRepository implements AdminDashboardRepository {
  Either<Failure, List<AdminUserEntity>>? usersResult;
  Either<Failure, AdminAnalyticsEntity>? analyticsResult;
  Either<Failure, void>? toggleResult;

  String? lastToggleUserId;
  bool? lastToggleActive;

  @override
  Future<Either<Failure, List<AdminUserEntity>>> getUsers() async =>
      usersResult ?? const Right([]);

  @override
  Future<Either<Failure, AdminAnalyticsEntity>> getAnalytics() async =>
      analyticsResult ??
      const Right(AdminAnalyticsEntity(
        totalUsers: 0,
        totalListings: 0,
        pendingListings: 0,
        flaggedListings: 0,
        totalInquiries: 0,
        activeUsers: 0,
      ));

  @override
  Future<Either<Failure, void>> toggleUserStatus(
      String userId, bool isActive) async {
    lastToggleUserId = userId;
    lastToggleActive = isActive;
    return toggleResult ?? const Right(null);
  }
}

void main() {
  late _FakeAdminRepository repo;

  setUp(() {
    repo = _FakeAdminRepository();
  });

  group('GetAdminAnalytics', () {
    test('calls repository.getAnalytics and returns result', () async {
      const analytics = AdminAnalyticsEntity(
        totalUsers: 100,
        totalListings: 50,
        pendingListings: 5,
        flaggedListings: 2,
        totalInquiries: 200,
        activeUsers: 80,
      );
      repo.analyticsResult = const Right(analytics);
      final usecase = GetAdminAnalytics(repo);

      final result = await usecase(const NoParams());

      expect(result, const Right(analytics));
    });

    test('propagates failure', () async {
      repo.analyticsResult = const Left(NetworkFailure());
      final usecase = GetAdminAnalytics(repo);

      final result = await usecase(const NoParams());

      expect(result, const Left(NetworkFailure()));
    });
  });

  group('AdminDashboardRepository.getUsers', () {
    test('returns list of users on success', () async {
      final users = [
        AdminUserEntity(
          id: 'u1',
          name: 'Alice',
          email: 'a@test.com',
          role: 'admin',
          isActive: true,
          createdAt: DateTime(2024),
        )
      ];
      repo.usersResult = Right(users);

      final result = await repo.getUsers();

      result.fold(
        (_) => fail('expected Right'),
        (list) => expect(list.first.id, 'u1'),
      );
    });

    test('propagates failure', () async {
      repo.usersResult = const Left(NetworkFailure());

      final result = await repo.getUsers();

      expect(result, const Left(NetworkFailure()));
    });
  });

  group('ToggleUserStatus', () {
    test('passes userId and isActive to repository', () async {
      final usecase = ToggleUserStatus(repo);

      await usecase('user-42', isActive: false);

      expect(repo.lastToggleUserId, 'user-42');
      expect(repo.lastToggleActive, isFalse);
    });

    test('returns Right on success', () async {
      repo.toggleResult = const Right(null);
      final usecase = ToggleUserStatus(repo);

      final result = await usecase('u1', isActive: true);

      expect(result.isRight(), isTrue);
    });

    test('returns Left on failure', () async {
      repo.toggleResult = const Left(NetworkFailure());
      final usecase = ToggleUserStatus(repo);

      final result = await usecase('u1', isActive: true);

      expect(result, const Left(NetworkFailure()));
    });
  });
}
