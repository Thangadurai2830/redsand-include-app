import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_dispute_entity.dart';
import '../entities/pagination_meta.dart';
import '../repositories/admin_repository.dart';

class GetDisputes implements UseCase<PaginatedResult<AdminDisputeEntity>, GetDisputesParams> {
  final AdminRepository repository;
  const GetDisputes(this.repository);

  @override
  Future<Either<Failure, PaginatedResult<AdminDisputeEntity>>> call(GetDisputesParams params) =>
      repository.getDisputes(page: params.page, limit: params.limit, status: params.status);
}

class GetDisputesParams extends Equatable {
  final int page;
  final int limit;
  final String? status;

  const GetDisputesParams({this.page = 1, this.limit = 20, this.status});

  @override
  List<Object?> get props => [page, limit, status];
}
