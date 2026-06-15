import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_stats_entity.dart';
import '../repositories/admin_repository.dart';

class GetPlatformStats implements UseCase<AdminPlatformStatsEntity, NoParams> {
  final AdminRepository repository;
  GetPlatformStats(this.repository);

  @override
  Future<Either<Failure, AdminPlatformStatsEntity>> call(NoParams params) =>
      repository.getPlatformStats();
}
