import 'package:dio/dio.dart';

import '../../domain/entities/saved_listing_entity.dart';
import '../models/saved_listing_model.dart';
import '../../../../../core/error/error_handler.dart';

abstract class SavedListingsRemoteDataSource {
  Future<List<SavedListingEntity>> getSavedListings();
  Future<void> addSavedListing(String listingId);
  Future<void> removeSavedListing(String listingId);
}

class SavedListingsRemoteDataSourceImpl
    implements SavedListingsRemoteDataSource {
  final Dio dio;

  SavedListingsRemoteDataSourceImpl({required this.dio});

  @override
  Future<List<SavedListingEntity>> getSavedListings() async {
    final response = await dio.get('/api/user/saved-listings');
    final data = _extractCollection(response.data);
    return data.map((item) => SavedListingModel.fromJson(item)).toList();
  }

  @override
  Future<void> addSavedListing(String listingId) async {
    try {
      await dio.post('/api/user/saved-listings', data: {'listingId': listingId});
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<void> removeSavedListing(String listingId) async {
    try {
      await dio.delete('/api/user/saved-listings/$listingId');
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  List<Map<String, dynamic>> _extractCollection(Object? payload) {
    if (payload is List) {
      return payload.whereType<Map<String, dynamic>>().toList();
    }
    if (payload is Map<String, dynamic>) {
      final candidate =
          payload['data'] ?? payload['saved_listings'] ?? payload['items'];
      if (candidate is List) {
        return candidate.whereType<Map<String, dynamic>>().toList();
      }
    }
    return const [];
  }
}
