import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../repositories/notification_repository.dart';

class MarkAllNotificationsRead {
  final NotificationRepository repository;
  MarkAllNotificationsRead(this.repository);

  Future<Either<Failure, int>> call() => repository.markAllRead();
}
