import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_listing_entity.dart';
import '../repositories/admin_repository.dart';

class RejectListingParams extends Equatable {
  final String id;
  final String? reason;

  const RejectListingParams({required this.id, this.reason});

  @override
  List<Object?> get props => [id, reason];
}

class RejectListing implements UseCase<AdminListingEntity, RejectListingParams> {
  final AdminRepository repository;
  RejectListing(this.repository);

  @override
  Future<Either<Failure, AdminListingEntity>> call(RejectListingParams params) =>
      repository.rejectListing(params.id, reason: params.reason);
}
