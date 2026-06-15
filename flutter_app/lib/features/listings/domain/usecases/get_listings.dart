import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/listing_entity.dart';
import '../repositories/listings_repository.dart';

class GetListings extends UseCase<List<ListingEntity>, GetListingsParams> {
  final ListingsRepository repository;

  GetListings(this.repository);

  @override
  Future<Either<Failure, List<ListingEntity>>> call(
      GetListingsParams params) async {
    return repository.getListings(
      page: params.page,
      pageSize: params.pageSize,
      query: params.query,
      listingFor: params.listingFor,
      type: params.type,
      city: params.city,
    );
  }
}

class GetListingsParams extends Equatable {
  final int page;
  final int pageSize;
  final String? query;
  final String? listingFor;
  final String? type;
  final String? city;

  const GetListingsParams({
    this.page = 1,
    this.pageSize = 20,
    this.query,
    this.listingFor,
    this.type,
    this.city,
  });

  @override
  List<Object?> get props => [page, pageSize, query, listingFor, type, city];
}
