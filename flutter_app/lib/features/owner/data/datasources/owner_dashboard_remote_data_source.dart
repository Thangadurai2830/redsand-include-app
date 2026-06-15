import 'package:dio/dio.dart';

import '../../domain/entities/owner_profile.dart';
import '../models/owner_analytics_model.dart';
import '../models/owner_buyer_interest_model.dart';
import '../models/owner_dashboard_json.dart';
import '../models/owner_listing_model.dart';
import '../models/owner_profile_model.dart';
import '../../../../../core/error/error_handler.dart';

abstract class OwnerDashboardRemoteDataSource {
  Future<OwnerProfile> getProfile();
  Future<OwnerProfile> updateProfile(Map<String, dynamic> fields);
  Future<void> deleteProfile();
  Future<List<OwnerListingModel>> getListings();
  Future<OwnerListingModel> getListing(String listingId);
  Future<List<OwnerBuyerInterestModel>> getInterests({
    int page,
    int limit,
    String? status,
    String? score,
  });
  Future<OwnerAnalyticsModel> getAnalytics();
  Future<void> boostListing(String listingId);
  Future<OwnerListingModel> updateListing(
      String listingId, Map<String, dynamic> fields);
  Future<OwnerListingModel> updateListingStatus(
      String listingId, String status);
  Future<void> deleteListing(String listingId);
  Future<OwnerListingModel> uploadListingMedia(
      String listingId, String filePath);
  Future<void> deleteListingMedia(String listingId, String mediaId);
}

class OwnerDashboardRemoteDataSourceImpl
    implements OwnerDashboardRemoteDataSource {
  final Dio dio;

  OwnerDashboardRemoteDataSourceImpl({required this.dio});

  @override
  Future<OwnerProfileModel> getProfile() async {
    try {
      final response = await dio.get('/api/owner');
      return OwnerProfileModel.fromJson(response.data);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<OwnerProfileModel> updateProfile(Map<String, dynamic> fields) async {
    try {
      final response = await dio.patch('/api/owner', data: fields);
      return OwnerProfileModel.fromJson(response.data);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<void> deleteProfile() async {
    try {
      await dio.delete('/api/owner');
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<List<OwnerListingModel>> getListings() async {
    final response = await dio.get('/api/owner/listings');
    final payload = response.data is Map<String, dynamic>
        ? response.data as Map<String, dynamic>
        : <String, dynamic>{'data': response.data};
    return unwrapList(payload)
        .map(OwnerListingModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<OwnerListingModel> getListing(String listingId) async {
    try {
      final response = await dio.get('/api/owner/listings/$listingId');
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return OwnerListingModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<List<OwnerBuyerInterestModel>> getInterests({
    int page = 1,
    int limit = 20,
    String? status,
    String? score,
  }) async {
    final response = await dio.get('/api/owner/interests', queryParameters: {
      'page': page,
      'limit': limit,
      if (status != null) 'status': status,
      if (score != null) 'score': score,
    });
    final payload = response.data is Map<String, dynamic>
        ? response.data as Map<String, dynamic>
        : <String, dynamic>{'data': response.data};
    return unwrapList(payload)
        .map(OwnerBuyerInterestModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<OwnerAnalyticsModel> getAnalytics() async {
    try {
      final response = await dio.get('/api/owner/analytics');
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return OwnerAnalyticsModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<void> boostListing(String listingId) async {
    try {
      await dio.post(
        '/api/owner/listings/$listingId/boost',
        data: {'boostType': 'FEATURED', 'duration': 7},
      );
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<OwnerListingModel> updateListing(
      String listingId, Map<String, dynamic> fields) async {
    try {
      final response =
          await dio.patch('/api/owner/listings/$listingId', data: fields);
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return OwnerListingModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  static String _toPrismaStatus(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return 'ACTIVE';
      case 'rented':
        return 'RENTED';
      case 'draft':
      case 'pending':
        return 'PENDING';
      default:
        return status.toUpperCase();
    }
  }

  @override
  Future<OwnerListingModel> updateListingStatus(
      String listingId, String status) async {
    try {
      final response = await dio.patch(
        '/api/owner/listings/$listingId',
        data: {'status': _toPrismaStatus(status)},
      );
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return OwnerListingModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<void> deleteListing(String listingId) async {
    try {
      await dio.delete('/api/owner/listings/$listingId');
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<OwnerListingModel> uploadListingMedia(
      String listingId, String filePath) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath),
      });
      final response = await dio.post(
        '/api/owner/listings/$listingId/media',
        data: formData,
      );
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return OwnerListingModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<void> deleteListingMedia(String listingId, String mediaId) async {
    try {
      await dio.delete('/api/owner/listings/$listingId/media/$mediaId');
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }
}
