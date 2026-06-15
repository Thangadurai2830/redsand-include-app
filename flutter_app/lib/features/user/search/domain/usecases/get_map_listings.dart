import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/map_listing.dart';
import '../entities/search_query.dart';
import '../repositories/search_repository.dart';

class GetMapListingsUseCase
    implements UseCase<List<MapListing>, SearchQuery> {
  final SearchRepository repository;
  GetMapListingsUseCase(this.repository);

  @override
  Future<Either<Failure, List<MapListing>>> call(SearchQuery params) {
    return repository.getMapListings(params);
  }
}
