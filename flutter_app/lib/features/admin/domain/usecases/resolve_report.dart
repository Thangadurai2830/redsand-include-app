import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_moderation_entity.dart';
import '../repositories/admin_repository.dart';

class ResolveReportParams extends Equatable {
  final String id;
  final String status;
  final String? note;

  const ResolveReportParams({required this.id, required this.status, this.note});

  @override
  List<Object?> get props => [id, status, note];
}

class ResolveReport implements UseCase<AdminModerationEntity, ResolveReportParams> {
  final AdminRepository repository;
  ResolveReport(this.repository);

  @override
  Future<Either<Failure, AdminModerationEntity>> call(ResolveReportParams params) =>
      repository.resolveReport(params.id, status: params.status, note: params.note);
}
