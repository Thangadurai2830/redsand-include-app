import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/notification_entity.dart';
import '../repositories/notification_repository.dart';

class GetNotificationHistory {
  final NotificationRepository repository;
  GetNotificationHistory(this.repository);

  Future<Either<Failure, NotificationPage>> call(
          {int page = 1, int limit = 20, int days = 30}) =>
      repository.getNotificationHistory(page: page, limit: limit, days: days);
}
