import 'package:dio/dio.dart';

import '../../domain/entities/profile_update_request.dart';
import '../models/site_visit_record_model.dart';
import '../models/user_profile_model.dart';
import '../../../../../core/error/error_handler.dart';

abstract class ProfileRemoteDataSource {
  Future<UserProfileModel> fetchProfile();
  Future<UserProfileModel> updateProfile(ProfileUpdateRequest request);
  Future<List<SiteVisitRecordModel>> fetchSiteVisits();
  Future<void> cancelSiteVisit(String visitId);
  Future<SiteVisitRecordModel> updateSiteVisitStatus(
      String visitId, String status);
  Future<void> deleteAccount();
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  final Dio dio;

  ProfileRemoteDataSourceImpl({required this.dio});

  @override
  Future<UserProfileModel> fetchProfile() async {
    try {
      final response = await dio.get('/api/user');
      return UserProfileModel.fromJson(_asMap(response.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<UserProfileModel> updateProfile(ProfileUpdateRequest request) async {
    try {
      final response = await dio.patch(
        '/api/user/profile',
        data: request.toJson(),
      );
      return UserProfileModel.fromJson(_asMap(response.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<List<SiteVisitRecordModel>> fetchSiteVisits() async {
    final response = await dio.get('/api/user/site-visits');
    final data = response.data;
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(SiteVisitRecordModel.fromJson)
          .toList();
    }
    if (data is Map<String, dynamic>) {
      final nested = data['data'];
      if (nested is List) {
        return nested
            .whereType<Map<String, dynamic>>()
            .map(SiteVisitRecordModel.fromJson)
            .toList();
      }
    }
    return <SiteVisitRecordModel>[];
  }

  @override
  Future<void> cancelSiteVisit(String visitId) async {
    try {
      await dio.delete('/api/user/site-visits/$visitId');
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<SiteVisitRecordModel> updateSiteVisitStatus(
      String visitId, String status) async {
    try {
      final response = await dio.put(
        '/api/user/site-visits/$visitId',
        data: {'status': status},
      );
      return SiteVisitRecordModel.fromJson(_asMap(response.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await dio.delete('/api/user/account');
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    return const <String, dynamic>{};
  }
}
