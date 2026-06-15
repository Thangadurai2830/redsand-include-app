import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_stats_entity.dart';
import '../repositories/admin_repository.dart';

class GetDashboardStats implements UseCase<AdminDashboardStatsEntity, NoParams> {
  final AdminRepository repository;
  GetDashboardStats(this.repository);

  @override
  Future<Either<Failure, AdminDashboardStatsEntity>> call(NoParams params) =>
      repository.getDashboardStats();
}
