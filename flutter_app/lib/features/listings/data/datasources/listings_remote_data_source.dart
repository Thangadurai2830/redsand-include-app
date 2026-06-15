import 'package:dio/dio.dart';

import '../../../owner/data/models/owner_dashboard_json.dart';
import '../models/listing_model.dart';
import '../../../../core/error/error_handler.dart';

abstract class ListingsRemoteDataSource {
  Future<List<ListingModel>> getListings({
    int page = 1,
    int pageSize = 20,
    String? query,
    String? listingFor,
    String? type,
    String? city,
  });

  Future<ListingModel> getListingById(String id);

  Future<ListingModel> createListing(Map<String, dynamic> fields);

  Future<ListingModel> updateListing(String id, Map<String, dynamic> fields);

  Future<void> deleteListing(String id);

  Future<ListingModel> updateListingStatus(String id, String status);

  Future<void> deleteListingMedia(String mediaId);
}

class ListingsRemoteDataSourceImpl implements ListingsRemoteDataSource {
  final Dio dio;

  ListingsRemoteDataSourceImpl({required this.dio});

  @override
  Future<List<ListingModel>> getListings({
    int page = 1,
    int pageSize = 20,
    String? query,
    String? listingFor,
    String? type,
    String? city,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'limit': pageSize,
      if (query != null && query.isNotEmpty) 'q': query,
      if (listingFor != null) 'listing_for': listingFor,
      if (type != null) 'type': type,
      if (city != null) 'city': city,
    };
    final response = await dio.get(
      '/api/listings',
      queryParameters: queryParams,
    );
    final payload = response.data is Map<String, dynamic>
        ? response.data as Map<String, dynamic>
        : <String, dynamic>{'data': response.data};
    return unwrapList(payload)
        .map(ListingModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<ListingModel> getListingById(String id) async {
    try {
      final response = await dio.get('/api/listings/$id');
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return ListingModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<ListingModel> createListing(Map<String, dynamic> fields) async {
    try {
      final response = await dio.post('/api/listings', data: fields);
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return ListingModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<ListingModel> updateListing(
      String id, Map<String, dynamic> fields) async {
    try {
      final response = await dio.put('/api/listings/$id', data: fields);
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return ListingModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<void> deleteListing(String id) async {
    try {
      await dio.delete('/api/listings/$id');
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<ListingModel> updateListingStatus(String id, String status) async {
    try {
      final response = await dio.patch(
        '/api/listings/$id/status',
        data: {'status': status},
      );
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return ListingModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<void> deleteListingMedia(String mediaId) async {
    try {
      await dio.delete('/api/listings/media/$mediaId');
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }
}
