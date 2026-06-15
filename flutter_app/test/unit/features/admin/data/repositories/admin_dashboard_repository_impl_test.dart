import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/admin/data/datasources/admin_dashboard_remote_data_source.dart';
import 'package:flutter_app/features/admin/data/models/admin_analytics_model.dart';
import 'package:flutter_app/features/admin/data/models/admin_user_model.dart';
import 'package:flutter_app/features/admin/data/repositories/admin_dashboard_repository_impl.dart';

class _FakeDataSource implements AdminDashboardRemoteDataSource {
  List<AdminUserModel>? usersToReturn;
  AdminAnalyticsModel? analyticsToReturn;
  bool shouldThrowDio = false;
  bool shouldThrowGeneric = false;

  @override
  Future<List<AdminUserModel>> getUsers() async {
    if (shouldThrowDio) {
      throw const NetworkFailure();
    }
    if (shouldThrowGeneric) throw Exception('unknown');
    return usersToReturn ?? [];
  }

  @override
  Future<AdminAnalyticsModel> getAnalytics() async {
    if (shouldThrowDio) {
      throw const NetworkFailure();
    }
    if (shouldThrowGeneric) throw Exception('unknown');
    return analyticsToReturn ??
        const AdminAnalyticsModel(
          totalUsers: 0,
          totalListings: 0,
          pendingListings: 0,
          flaggedListings: 0,
          totalInquiries: 0,
          activeUsers: 0,
        );
  }

  @override
  Future<void> toggleUserStatus(String userId, bool isActive) async {
    if (shouldThrowDio) {
      throw const NetworkFailure();
    }
    if (shouldThrowGeneric) throw Exception('unknown');
  }
}

void main() {
  late _FakeDataSource dataSource;
  late AdminDashboardRepositoryImpl repository;

  setUp(() {
    dataSource = _FakeDataSource();
    repository = AdminDashboardRepositoryImpl(remoteDataSource: dataSource);
  });

  group('AdminDashboardRepositoryImpl.getUsers', () {
    test('returns Right with users on success', () async {
      final user = AdminUserModel(
        id: 'u1',
        name: 'Alice',
        email: 'alice@test.com',
        role: 'admin',
        isActive: true,
        createdAt: DateTime(2024),
      );
      dataSource.usersToReturn = [user];

      final result = await repository.getUsers();

      expect(result.isRight(), isTrue);
      result.fold((_) {}, (users) => expect(users.first.id, 'u1'));
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      dataSource.shouldThrowDio = true;

      final result = await repository.getUsers();

      expect(result, const Left(NetworkFailure()));
    });

    test('returns Left(NetworkFailure) on generic exception', () async {
      dataSource.shouldThrowGeneric = true;

      final result = await repository.getUsers();

      expect(result, const Left(NetworkFailure()));
    });
  });

  group('AdminDashboardRepositoryImpl.getAnalytics', () {
    test('returns Right with analytics on success', () async {
      dataSource.analyticsToReturn = const AdminAnalyticsModel(
        totalUsers: 5,
        totalListings: 10,
        pendingListings: 2,
        flaggedListings: 1,
        totalInquiries: 50,
        activeUsers: 4,
      );

      final result = await repository.getAnalytics();

      expect(result.isRight(), isTrue);
      result.fold((_) {}, (a) => expect(a.totalUsers, 5));
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      dataSource.shouldThrowDio = true;

      final result = await repository.getAnalytics();

      expect(result, const Left(NetworkFailure()));
    });
  });

  group('AdminDashboardRepositoryImpl.toggleUserStatus', () {
    test('returns Right(null) on success', () async {
      final result = await repository.toggleUserStatus('u1', true);

      expect(result.isRight(), isTrue);
    });

    test('returns Left(NetworkFailure) on DioException', () async {
      dataSource.shouldThrowDio = true;

      final result = await repository.toggleUserStatus('u1', false);

      expect(result, const Left(NetworkFailure()));
    });
  });
}
