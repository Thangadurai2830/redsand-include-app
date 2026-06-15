import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/notification_entity.dart';
import '../repositories/notification_repository.dart';

class GetNotifications {
  final NotificationRepository repository;
  GetNotifications(this.repository);

  Future<Either<Failure, NotificationPage>> call(
          {int page = 1, int limit = 20}) =>
      repository.getNotifications(page: page, limit: limit);
}
