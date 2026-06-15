import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/user/notifications/data/datasources/notification_remote_data_source.dart';
import 'package:flutter_app/features/user/notifications/data/repositories/notification_repository_impl.dart';
import 'package:flutter_app/features/user/notifications/domain/entities/notification_entity.dart';

class MockNotificationRemoteDataSource extends Mock
    implements NotificationRemoteDataSource {}

void main() {
  late NotificationRepositoryImpl repository;
  late MockNotificationRemoteDataSource mockDataSource;

  setUp(() {
    mockDataSource = MockNotificationRemoteDataSource();
    repository = NotificationRepositoryImpl(remoteDataSource: mockDataSource);
  });

  group('NotificationRepositoryImpl', () {
    const emptyPage = NotificationPage(items: [], total: 0, page: 1, limit: 20, totalPages: 0);

    test('getNotifications returns page on success', () async {
      when(() => mockDataSource.getNotifications(
            page: any(named: 'page'), limit: any(named: 'limit'),
          )).thenAnswer((_) async => emptyPage);
      final result = await repository.getNotifications();
      expect(result, const Right(emptyPage));
    });

    test('getNotifications returns NetworkFailure on error', () async {
      when(() => mockDataSource.getNotifications(
            page: any(named: 'page'), limit: any(named: 'limit'),
          )).thenThrow(const NetworkFailure());
      final result = await repository.getNotifications();
      expect(result.isLeft(), true);
    });
  });
}
