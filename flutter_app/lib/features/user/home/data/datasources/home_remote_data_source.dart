import 'package:dio/dio.dart';
import '../../domain/entities/search_params.dart';
import '../models/home_model.dart';

abstract class HomeRemoteDataSource {
  Future<List<ListingModel>> getFeaturedListings(String listingFor);
  Future<List<ListingModel>> getRecommendedListings(String listingFor);
  Future<List<ListingModel>> searchListings(SearchParams params);
  Future<List<SearchSuggestionModel>> getSearchSuggestions(String query);
  Future<List<SellerModel>> getReputedSellers();
  Future<List<BlogArticleModel>> getBlogArticles();
  Future<List<InvestmentOpportunityModel>> getInvestmentOpportunities();
}

class HomeRemoteDataSourceImpl implements HomeRemoteDataSource {
  final Dio dio;
  HomeRemoteDataSourceImpl({required this.dio});

  @override
  Future<List<ListingModel>> getFeaturedListings(String listingFor) async {
    final response = await dio.get(
      '/api/listings/featured',
      queryParameters: {'listing_for': listingFor},
    );
    return _parseList(response.data, ListingModel.fromJson);
  }

  @override
  Future<List<ListingModel>> getRecommendedListings(String listingFor) async {
    final response = await dio.get(
      '/api/listings/recommended',
      queryParameters: {'listing_for': listingFor},
    );
    return _parseList(response.data, ListingModel.fromJson);
  }

  @override
  Future<List<ListingModel>> searchListings(SearchParams params) async {
    final response = await dio.get(
      '/api/search',
      queryParameters: {
        'q': params.query,
        ...params.filter.toQueryParameters()
      },
    );
    return _parseList(response.data, ListingModel.fromJson);
  }

  @override
  Future<List<SearchSuggestionModel>> getSearchSuggestions(String query) async {
    final response = await dio.get(
      '/api/search/suggestions',
      queryParameters: {'q': query},
    );
    return _parseList(response.data, SearchSuggestionModel.fromJson);
  }

  @override
  Future<List<SellerModel>> getReputedSellers() async {
    final response = await dio.get('/api/sellers/reputed');
    return _parseList(response.data, SellerModel.fromJson);
  }

  @override
  Future<List<BlogArticleModel>> getBlogArticles() async {
    final response = await dio.get('/api/blogs');
    return _parseList(response.data, BlogArticleModel.fromJson);
  }

  @override
  Future<List<InvestmentOpportunityModel>> getInvestmentOpportunities() async {
    final response = await dio.get('/api/investments');
    return _parseList(response.data, InvestmentOpportunityModel.fromJson);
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
