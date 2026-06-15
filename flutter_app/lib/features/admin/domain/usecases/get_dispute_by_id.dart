import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_dispute_entity.dart';
import '../repositories/admin_repository.dart';

class GetDisputeById implements UseCase<AdminDisputeEntity, GetDisputeByIdParams> {
  final AdminRepository repository;
  const GetDisputeById(this.repository);

  @override
  Future<Either<Failure, AdminDisputeEntity>> call(GetDisputeByIdParams params) =>
      repository.getDisputeById(params.id);
}

class GetDisputeByIdParams extends Equatable {
  final String id;
  const GetDisputeByIdParams(this.id);

  @override
  List<Object?> get props => [id];
}
