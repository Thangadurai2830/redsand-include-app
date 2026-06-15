import 'package:dio/dio.dart';
import '../../../home/data/models/home_model.dart';
import '../../domain/entities/search_query.dart';
import '../models/map_listing_model.dart';
import '../models/search_result_page_model.dart';
import '../../../../../core/error/error_handler.dart';

abstract class SearchRemoteDataSource {
  Future<SearchResultPageModel> search(SearchQuery query);
  Future<List<SearchSuggestionModel>> getSuggestions(String query);
  Future<List<MapListingModel>> getMapListings(SearchQuery query);
}

class SearchRemoteDataSourceImpl implements SearchRemoteDataSource {
  final Dio dio;
  SearchRemoteDataSourceImpl({required this.dio});

  @override
  Future<SearchResultPageModel> search(SearchQuery query) async {
    try {
      final response = await dio.get(
        '/api/search',
        queryParameters: {
          'q': query.query,
          'page': query.page,
          'page_size': query.pageSize,
          ...query.filter.toQueryParameters(),
        },
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return SearchResultPageModel.fromJson(data, query.page, query.pageSize);
      }
      if (data is List) {
        return SearchResultPageModel.fromList(data, query.page, query.pageSize);
      }
      return SearchResultPageModel(
          listings: const [], total: 0, page: query.page, pageSize: query.pageSize);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<List<SearchSuggestionModel>> getSuggestions(String query) async {
    final response = await dio.get(
      '/api/search/suggestions',
      queryParameters: {'q': query},
    );
    return _parseList(response.data, SearchSuggestionModel.fromJson);
  }

  @override
  Future<List<MapListingModel>> getMapListings(SearchQuery query) async {
    final response = await dio.get(
      '/api/search/map',
      queryParameters: {
        'q': query.query,
        ...query.filter.toQueryParameters(),
      },
    );
    return _parseList(response.data, MapListingModel.fromJson);
  }

  List<T> _parseList<T>(
      Object? payload, T Function(Map<String, dynamic>) fromJson) {
    List<dynamic> items;
    if (payload is List) {
      items = payload;
    } else if (payload is Map<String, dynamic>) {
      final candidate =
          payload['data'] ?? payload['items'] ?? payload['results'];
      items = candidate is List ? candidate : const [];
    } else {
      return const [];
    }
    return items
        .whereType<Map<String, dynamic>>()
        .map(fromJson)
        .toList(growable: false);
  }
}
