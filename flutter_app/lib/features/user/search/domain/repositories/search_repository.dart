import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../../../home/domain/entities/search_suggestion_entity.dart';
import '../entities/map_listing.dart';
import '../entities/search_query.dart';
import '../entities/search_result_page.dart';

abstract class SearchRepository {
  Future<Either<Failure, SearchResultPage>> search(SearchQuery query);
  Future<Either<Failure, List<SearchSuggestionEntity>>> getSuggestions(
      String query);
  Future<Either<Failure, List<MapListing>>> getMapListings(SearchQuery query);
}
