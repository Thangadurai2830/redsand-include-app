import 'package:dio/dio.dart';

import '../../domain/entities/contact_history_entity.dart';
import '../../domain/entities/revealed_contact_entity.dart';
import '../models/contact_history_model.dart';
import '../models/revealed_contact_model.dart';
import '../../../../../core/error/error_handler.dart';

abstract class ContactRemoteDataSource {
  Future<RevealedContactEntity> revealContact(String listingId);
  Future<String> sendEnquiry(String listingId, {String? message});
  Future<List<ContactHistoryEntity>> getContactHistory({
    int page,
    int limit,
    String? type,
  });
}

class ContactRemoteDataSourceImpl implements ContactRemoteDataSource {
  final Dio dio;

  ContactRemoteDataSourceImpl({required this.dio});

  @override
  Future<RevealedContactEntity> revealContact(String listingId) async {
    try {
      final response =
          await dio.post('/api/contact/reveal/$listingId');
      final data = _unwrap(response.data);
      return RevealedContactModel.fromJson(data);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<String> sendEnquiry(String listingId, {String? message}) async {
    try {
      final response = await dio.post('/api/contact/request', data: {
        'listingId': listingId,
        if (message != null && message.trim().isNotEmpty) 'message': message.trim(),
      });
      return _extractMessage(response.data) ?? 'Enquiry sent successfully';
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<List<ContactHistoryEntity>> getContactHistory({
    int page = 1,
    int limit = 20,
    String? type,
  }) async {
    final response = await dio.get('/api/contact/history', queryParameters: {
      'page': page,
      'limit': limit,
      if (type != null) 'type': type,
    });
    final list = _unwrapList(response.data);
    return list.map(ContactHistoryModel.fromJson).toList(growable: false);
  }

  Map<String, dynamic> _unwrap(dynamic data) {
    if (data is Map<String, dynamic>) {
      final d = data['data'];
      if (d is Map<String, dynamic>) return d;
      return data;
    }
    return <String, dynamic>{};
  }

  List<Map<String, dynamic>> _unwrapList(dynamic data) {
    if (data is List) {
      return data.whereType<Map<String, dynamic>>().toList(growable: false);
    }
    if (data is Map<String, dynamic>) {
      for (final key in const ['data', 'items', 'results', 'history']) {
        final v = data[key];
        if (v is List) {
          return v.whereType<Map<String, dynamic>>().toList(growable: false);
        }
      }
    }
    return const [];
  }

  String? _extractMessage(dynamic data) {
    if (data is Map<String, dynamic>) {
      final msg = data['message'];
      if (msg is String && msg.trim().isNotEmpty) return msg.trim();
    }
    return null;
  }
}
