import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../repositories/admin_dashboard_repository.dart';

class ToggleUserStatus {
  final AdminDashboardRepository repository;

  ToggleUserStatus(this.repository);

  Future<Either<Failure, void>> call(String userId, {required bool isActive}) {
    return repository.toggleUserStatus(userId, isActive);
  }
}
