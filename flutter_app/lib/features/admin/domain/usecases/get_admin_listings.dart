import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/admin_listing_entity.dart';
import '../entities/pagination_meta.dart';
import '../repositories/admin_repository.dart';

class GetAdminListingsParams extends Equatable {
  final int page;
  final int limit;
  final String? status;
  final String? city;

  const GetAdminListingsParams({this.page = 1, this.limit = 20, this.status, this.city});

  @override
  List<Object?> get props => [page, limit, status, city];
}

class GetAdminListings implements UseCase<PaginatedResult<AdminListingEntity>, GetAdminListingsParams> {
  final AdminRepository repository;
  GetAdminListings(this.repository);

  @override
  Future<Either<Failure, PaginatedResult<AdminListingEntity>>> call(GetAdminListingsParams params) =>
      repository.getListings(page: params.page, limit: params.limit, status: params.status, city: params.city);
}
