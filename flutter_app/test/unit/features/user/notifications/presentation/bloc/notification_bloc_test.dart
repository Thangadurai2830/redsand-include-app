import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/user/notifications/domain/usecases/get_notifications.dart';
import 'package:flutter_app/features/user/notifications/domain/usecases/get_notification_history.dart';
import 'package:flutter_app/features/user/notifications/domain/usecases/mark_notification_read.dart';
import 'package:flutter_app/features/user/notifications/domain/usecases/mark_all_notifications_read.dart';
import 'package:flutter_app/features/user/notifications/domain/usecases/delete_notification.dart';
import 'package:flutter_app/features/user/notifications/domain/entities/notification_entity.dart';
import 'package:flutter_app/features/user/notifications/presentation/bloc/notification_bloc.dart';
import 'package:flutter_app/features/user/notifications/presentation/bloc/notification_event.dart';
import 'package:flutter_app/features/user/notifications/presentation/bloc/notification_state.dart';

class MockGetNotifications extends Mock implements GetNotifications {}
class MockGetNotificationHistory extends Mock implements GetNotificationHistory {}
class MockMarkNotificationRead extends Mock implements MarkNotificationRead {}
class MockMarkAllNotificationsRead extends Mock implements MarkAllNotificationsRead {}
class MockDeleteNotification extends Mock implements DeleteNotification {}

void main() {
  late NotificationBloc bloc;
  late MockGetNotifications mockGet;
  const emptyPage = NotificationPage(items: [], total: 0, page: 1, limit: 20, totalPages: 0);

  setUp(() {
    mockGet = MockGetNotifications();
    bloc = NotificationBloc(
      getNotifications: mockGet,
      getNotificationHistory: MockGetNotificationHistory(),
      markNotificationRead: MockMarkNotificationRead(),
      markAllNotificationsRead: MockMarkAllNotificationsRead(),
      deleteNotification: MockDeleteNotification(),
    );
  });
  tearDown(() => bloc.close());

  blocTest<NotificationBloc, NotificationState>(
    'emits loaded state on NotificationsLoadRequested success',
    build: () {
      when(() => mockGet()).thenAnswer((_) async => const Right(emptyPage));
      return bloc;
    },
    act: (b) => b.add(const NotificationsLoadRequested()),
    expect: () => [
      isA<NotificationState>().having((s) => s.status, 'status', NotificationStatus.loading),
      isA<NotificationState>().having((s) => s.status, 'status', NotificationStatus.success),
    ],
  );

  blocTest<NotificationBloc, NotificationState>(
    'emits error state on failure',
    build: () {
      when(() => mockGet()).thenAnswer((_) async => const Left(NetworkFailure()));
      return bloc;
    },
    act: (b) => b.add(const NotificationsLoadRequested()),
    expect: () => [
      isA<NotificationState>().having((s) => s.status, 'status', NotificationStatus.loading),
      isA<NotificationState>().having((s) => s.status, 'status', NotificationStatus.failure),
    ],
  );
}
