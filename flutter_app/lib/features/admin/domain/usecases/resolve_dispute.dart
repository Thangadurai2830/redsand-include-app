import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_dispute_entity.dart';
import '../repositories/admin_repository.dart';

class ResolveDispute implements UseCase<AdminDisputeEntity, ResolveDisputeParams> {
  final AdminRepository repository;
  const ResolveDispute(this.repository);

  @override
  Future<Either<Failure, AdminDisputeEntity>> call(ResolveDisputeParams params) =>
      repository.resolveDispute(params.id, status: params.status, resolution: params.resolution);
}

class ResolveDisputeParams extends Equatable {
  final String id;
  final String status;
  final String? resolution;

  const ResolveDisputeParams({required this.id, required this.status, this.resolution});

  @override
  List<Object?> get props => [id, status, resolution];
}
