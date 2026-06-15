import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_moderation_entity.dart';
import '../repositories/admin_repository.dart';

class ModerationAction implements UseCase<AdminModerationEntity, ModerationActionParams> {
  final AdminRepository repository;
  const ModerationAction(this.repository);

  @override
  Future<Either<Failure, AdminModerationEntity>> call(ModerationActionParams params) =>
      repository.moderationAction(params.type, params.id, action: params.action, reason: params.reason);
}

class ModerationActionParams extends Equatable {
  final String type;
  final String id;
  final String action;
  final String? reason;

  const ModerationActionParams({required this.type, required this.id, required this.action, this.reason});

  @override
  List<Object?> get props => [type, id, action, reason];
}
