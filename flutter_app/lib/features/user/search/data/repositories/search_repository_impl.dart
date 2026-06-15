import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../home/domain/entities/search_suggestion_entity.dart';
import '../../domain/entities/map_listing.dart';
import '../../domain/entities/search_query.dart';
import '../../domain/entities/search_result_page.dart';
import '../../domain/repositories/search_repository.dart';
import '../datasources/search_remote_data_source.dart';

class SearchRepositoryImpl implements SearchRepository {
  final SearchRemoteDataSource remoteDataSource;
  SearchRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, SearchResultPage>> search(SearchQuery query) async {
    try {
      return Right(await remoteDataSource.search(query));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<SearchSuggestionEntity>>> getSuggestions(
      String query) async {
    try {
      return Right(await remoteDataSource.getSuggestions(query));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (_) {
      return const Right([]);
    }
  }

  @override
  Future<Either<Failure, List<MapListing>>> getMapListings(
      SearchQuery query) async {
    try {
      return Right(await remoteDataSource.getMapListings(query));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }
}
