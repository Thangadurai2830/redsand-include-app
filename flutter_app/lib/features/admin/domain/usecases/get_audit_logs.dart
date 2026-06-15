import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_audit_log_entity.dart';
import '../entities/pagination_meta.dart';
import '../repositories/admin_repository.dart';

class GetAuditLogsParams extends Equatable {
  final int page;
  final int limit;

  const GetAuditLogsParams({this.page = 1, this.limit = 20});

  @override
  List<Object?> get props => [page, limit];
}

class GetAuditLogs implements UseCase<PaginatedResult<AdminAuditLogEntity>, GetAuditLogsParams> {
  final AdminRepository repository;
  GetAuditLogs(this.repository);

  @override
  Future<Either<Failure, PaginatedResult<AdminAuditLogEntity>>> call(GetAuditLogsParams params) =>
      repository.getAuditLogs(page: params.page, limit: params.limit);
}
