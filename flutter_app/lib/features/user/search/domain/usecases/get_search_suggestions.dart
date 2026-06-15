import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../../../home/domain/entities/search_suggestion_entity.dart';
import '../repositories/search_repository.dart';

class GetSearchSuggestionsUseCase
    implements UseCase<List<SearchSuggestionEntity>, SuggestionQuery> {
  final SearchRepository repository;
  GetSearchSuggestionsUseCase(this.repository);

  @override
  Future<Either<Failure, List<SearchSuggestionEntity>>> call(
      SuggestionQuery params) {
    return repository.getSuggestions(params.query);
  }
}

class SuggestionQuery extends Equatable {
  final String query;
  const SuggestionQuery(this.query);

  @override
  List<Object?> get props => [query];
}
