import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_user_entity.dart';
import '../repositories/admin_repository.dart';

class SetUserStatusParams extends Equatable {
  final String id;
  final bool isActive;

  const SetUserStatusParams({required this.id, required this.isActive});

  @override
  List<Object?> get props => [id, isActive];
}

class SetUserStatus implements UseCase<AdminUserEntity, SetUserStatusParams> {
  final AdminRepository repository;
  SetUserStatus(this.repository);

  @override
  Future<Either<Failure, AdminUserEntity>> call(SetUserStatusParams params) =>
      repository.setUserStatus(params.id, isActive: params.isActive);
}
