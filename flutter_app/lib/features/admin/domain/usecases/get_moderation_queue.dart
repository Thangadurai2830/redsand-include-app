import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_moderation_entity.dart';
import '../entities/pagination_meta.dart';
import '../repositories/admin_repository.dart';

class GetModerationQueueParams extends Equatable {
  final int page;
  final int limit;

  const GetModerationQueueParams({this.page = 1, this.limit = 20});

  @override
  List<Object?> get props => [page, limit];
}

class GetModerationQueue implements UseCase<PaginatedResult<AdminModerationEntity>, GetModerationQueueParams> {
  final AdminRepository repository;
  GetModerationQueue(this.repository);

  @override
  Future<Either<Failure, PaginatedResult<AdminModerationEntity>>> call(GetModerationQueueParams params) =>
      repository.getModerationQueue(page: params.page, limit: params.limit);
}
