import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/admin_user_entity.dart';
import '../entities/pagination_meta.dart';
import '../repositories/admin_repository.dart';

class GetAdminUsers implements UseCase<PaginatedResult<AdminUserEntity>, GetAdminUsersParams> {
  final AdminRepository repository;

  GetAdminUsers(this.repository);

  @override
  Future<Either<Failure, PaginatedResult<AdminUserEntity>>> call(GetAdminUsersParams params) {
    return repository.getUsers(page: params.page, limit: params.limit, role: params.role);
  }
}

class GetAdminUsersParams extends Equatable {
  final int page;
  final int limit;
  final String? role;

  const GetAdminUsersParams({this.page = 1, this.limit = 20, this.role});

  @override
  List<Object?> get props => [page, limit, role];
}
