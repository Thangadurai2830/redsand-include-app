import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/search_query.dart';
import '../entities/search_result_page.dart';
import '../repositories/search_repository.dart';

class SearchListingsUseCase
    implements UseCase<SearchResultPage, SearchQuery> {
  final SearchRepository repository;
  SearchListingsUseCase(this.repository);

  @override
  Future<Either<Failure, SearchResultPage>> call(SearchQuery params) {
    return repository.search(params);
  }
}
