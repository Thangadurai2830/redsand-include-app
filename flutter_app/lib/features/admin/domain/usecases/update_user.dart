import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_user_entity.dart';
import '../repositories/admin_repository.dart';

class UpdateUserParams extends Equatable {
  final String id;
  final Map<String, dynamic> data;

  const UpdateUserParams({required this.id, required this.data});

  @override
  List<Object?> get props => [id, data];
}

class UpdateUser implements UseCase<AdminUserEntity, UpdateUserParams> {
  final AdminRepository repository;
  UpdateUser(this.repository);

  @override
  Future<Either<Failure, AdminUserEntity>> call(UpdateUserParams params) =>
      repository.updateUser(params.id, params.data);
}
