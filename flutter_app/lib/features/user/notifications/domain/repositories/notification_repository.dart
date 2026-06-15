import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/notification_entity.dart';

abstract class NotificationRepository {
  Future<Either<Failure, NotificationPage>> getNotifications(
      {int page = 1, int limit = 20});

  Future<Either<Failure, NotificationPage>> getNotificationHistory(
      {int page = 1, int limit = 20, int days = 30});

  Future<Either<Failure, NotificationEntity>> markRead(String id);

  Future<Either<Failure, int>> markAllRead();

  Future<Either<Failure, void>> deleteNotification(String id);
}
