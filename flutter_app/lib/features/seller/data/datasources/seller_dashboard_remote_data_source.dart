import 'package:dio/dio.dart';

import '../../domain/entities/create_listing_params.dart';
import '../models/seller_analytics_model.dart';
import '../models/seller_buyer_inquiry_model.dart';
import '../models/seller_dashboard_json.dart';
import '../models/seller_lead_model.dart';
import '../models/seller_listing_detail_model.dart';
import '../models/seller_listing_model.dart';
import '../models/seller_profile_model.dart';
import '../../../../../core/error/error_handler.dart';

abstract class SellerDashboardRemoteDataSource {
  Future<SellerProfileModel> getSellerProfile();
  Future<List<SellerListingModel>> getListings();
  Future<SellerListingDetailModel> createListing(CreateListingParams params);
  Future<SellerListingDetailModel> getListingDetail(String listingId);
  Future<SellerListingDetailModel> updateListing(UpdateListingParams params);
  Future<void> deleteListing(String listingId);
  Future<SellerListingDetailModel> uploadListingMedia(
      UploadListingMediaParams params);
  Future<void> deleteListingMedia(DeleteListingMediaParams params);
  Future<List<SellerLeadModel>> getLeads();
  Future<SellerLeadModel> sendCounterOffer(CounterOfferParams params);
  Future<SellerAnalyticsModel> getAnalytics();
  // Legacy
  Future<List<SellerBuyerInquiryModel>> getInquiries();
  Future<void> featureListing(String listingId);
}

class SellerDashboardRemoteDataSourceImpl
    implements SellerDashboardRemoteDataSource {
  final Dio dio;

  SellerDashboardRemoteDataSourceImpl({required this.dio});

  @override
  Future<SellerProfileModel> getSellerProfile() async {
    try {
      final response = await dio.get('/api/seller');
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return SellerProfileModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<List<SellerListingModel>> getListings() async {
    final response = await dio.get('/api/seller/listings');
    final payload = response.data is Map<String, dynamic>
        ? response.data as Map<String, dynamic>
        : <String, dynamic>{'data': response.data};
    return unwrapList(payload)
        .map(SellerListingModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<SellerListingDetailModel> createListing(
      CreateListingParams params) async {
    try {
      final response =
          await dio.post('/api/seller/listings', data: params.toJson());
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return SellerListingDetailModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<SellerListingDetailModel> getListingDetail(String listingId) async {
    try {
      final response = await dio.get('/api/seller/listings/$listingId');
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return SellerListingDetailModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<SellerListingDetailModel> updateListing(
      UpdateListingParams params) async {
    try {
      final response = await dio.patch(
        '/api/seller/listings/${params.listingId}',
        data: params.toJson(),
      );
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return SellerListingDetailModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<void> deleteListing(String listingId) async {
    try {
      await dio.delete('/api/seller/listings/$listingId');
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<SellerListingDetailModel> uploadListingMedia(
      UploadListingMediaParams params) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(params.filePath),
      });
      final response = await dio.post(
        '/api/seller/listings/${params.listingId}/media',
        data: formData,
      );
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return SellerListingDetailModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<void> deleteListingMedia(DeleteListingMediaParams params) async {
    try {
      await dio.delete(
          '/api/seller/listings/${params.listingId}/media/${params.mediaId}');
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<List<SellerLeadModel>> getLeads() async {
    final response = await dio.get('/api/seller/leads');
    final payload = response.data is Map<String, dynamic>
        ? response.data as Map<String, dynamic>
        : <String, dynamic>{'data': response.data};
    final list = _unwrapLeads(payload);
    return list.map(SellerLeadModel.fromJson).toList(growable: false);
  }

  @override
  Future<SellerLeadModel> sendCounterOffer(CounterOfferParams params) async {
    try {
      final response = await dio.post(
        '/api/seller/leads/${params.leadId}/counter-offer',
        data: params.toJson(),
      );
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return SellerLeadModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<SellerAnalyticsModel> getAnalytics() async {
    try {
      final response = await dio.get('/api/seller/analytics');
      final payload = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{'data': response.data};
      return SellerAnalyticsModel.fromJson(payload);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<List<SellerBuyerInquiryModel>> getInquiries() async {
    final response = await dio.get('/api/seller/inquiries');
    final payload = response.data is Map<String, dynamic>
        ? response.data as Map<String, dynamic>
        : <String, dynamic>{'data': response.data};
    return unwrapList(payload)
        .map(SellerBuyerInquiryModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> featureListing(String listingId) async {
    try {
      await dio.post('/api/seller/listings/$listingId/feature');
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }
}

List<Map<String, dynamic>> _unwrapLeads(Map<String, dynamic> json) {
  final sources = [json['data'], json['leads'], json['items'], json['results']];
  for (final source in sources) {
    if (source is List) {
      return source
          .whereType<Map>()
          .map((m) => m
              .map((k, v) => MapEntry(k.toString(), v))
              .cast<String, dynamic>())
          .toList(growable: false);
    }
  }
  return const [];
}
