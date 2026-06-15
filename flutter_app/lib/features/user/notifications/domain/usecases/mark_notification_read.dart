import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/notification_entity.dart';
import '../repositories/notification_repository.dart';

class MarkNotificationRead {
  final NotificationRepository repository;
  MarkNotificationRead(this.repository);

  Future<Either<Failure, NotificationEntity>> call(String id) =>
      repository.markRead(id);
}
