import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_listing_entity.dart';
import '../repositories/admin_repository.dart';

class ApproveListingParams extends Equatable {
  final String id;
  const ApproveListingParams(this.id);

  @override
  List<Object?> get props => [id];
}

class ApproveListing implements UseCase<AdminListingEntity, ApproveListingParams> {
  final AdminRepository repository;
  ApproveListing(this.repository);

  @override
  Future<Either<Failure, AdminListingEntity>> call(ApproveListingParams params) =>
      repository.approveListing(params.id);
}
