import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_moderation_entity.dart';
import '../entities/pagination_meta.dart';
import '../repositories/admin_repository.dart';

class GetReportsParams extends Equatable {
  final int page;
  final int limit;
  final String? status;

  const GetReportsParams({this.page = 1, this.limit = 20, this.status});

  @override
  List<Object?> get props => [page, limit, status];
}

class GetReports implements UseCase<PaginatedResult<AdminModerationEntity>, GetReportsParams> {
  final AdminRepository repository;
  GetReports(this.repository);

  @override
  Future<Either<Failure, PaginatedResult<AdminModerationEntity>>> call(GetReportsParams params) =>
      repository.getReports(page: params.page, limit: params.limit, status: params.status);
}
