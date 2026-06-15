import 'package:dio/dio.dart';

import '../../domain/entities/lead_entity.dart';
import '../models/lead_model.dart';
import '../../../../../core/error/error_handler.dart';

abstract class LeadsRemoteDataSource {
  Future<LeadEntity> createLead(String listingId, {String? message});
  Future<LeadEntity> assignLead(String leadId, String agentId);
  Future<LeadEntity> updateLeadStatus(String leadId, String status,
      {String? score});
}

class LeadsRemoteDataSourceImpl implements LeadsRemoteDataSource {
  final Dio dio;

  LeadsRemoteDataSourceImpl({required this.dio});

  @override
  Future<LeadEntity> createLead(String listingId, {String? message}) async {
    try {
      final response = await dio.post(
        '/api/leads',
        data: {
          'listingId': listingId,
          if (message != null && message.isNotEmpty) 'message': message,
        },
      );
      return LeadModel.fromJson(_unwrap(response.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<LeadEntity> assignLead(String leadId, String agentId) async {
    try {
      final response = await dio.post(
        '/api/leads/assign',
        data: {'leadId': leadId, 'agentId': agentId},
      );
      return LeadModel.fromJson(_unwrap(response.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<LeadEntity> updateLeadStatus(String leadId, String status,
      {String? score}) async {
    try {
      final response = await dio.put(
        '/api/leads/$leadId/status',
        data: {
          'status': status,
          if (score != null) 'score': score,
        },
      );
      return LeadModel.fromJson(_unwrap(response.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  Map<String, dynamic> _unwrap(dynamic data) {
    if (data is Map<String, dynamic>) {
      final d = data['data'];
      if (d is Map<String, dynamic>) return d;
      return data;
    }
    return <String, dynamic>{};
  }
}
