import 'package:dio/dio.dart';

import '../../domain/entities/notification_entity.dart';
import '../models/notification_model.dart';
import '../../../../../core/error/error_handler.dart';

abstract class NotificationRemoteDataSource {
  Future<NotificationPage> getNotifications({int page = 1, int limit = 20});
  Future<NotificationPage> getNotificationHistory(
      {int page = 1, int limit = 20, int days = 30});
  Future<NotificationEntity> markRead(String id);
  Future<int> markAllRead();
  Future<void> deleteNotification(String id);
}

class NotificationRemoteDataSourceImpl implements NotificationRemoteDataSource {
  final Dio dio;

  NotificationRemoteDataSourceImpl({required this.dio});

  @override
  Future<NotificationPage> getNotifications(
      {int page = 1, int limit = 20}) async {
    try {
      final res = await dio.get(
        '/api/notifications',
        queryParameters: {'page': page, 'limit': limit},
      );
      return NotificationPageModel.fromJson(
          res.data as Map<String, dynamic>? ?? {});
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<NotificationPage> getNotificationHistory(
      {int page = 1, int limit = 20, int days = 30}) async {
    try {
      final res = await dio.get(
        '/api/notifications/history',
        queryParameters: {'page': page, 'limit': limit, 'days': days},
      );
      return NotificationPageModel.fromJson(
          res.data as Map<String, dynamic>? ?? {});
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<NotificationEntity> markRead(String id) async {
    try {
      final res = await dio.post('/api/notifications/$id/read');
      final payload = res.data as Map<String, dynamic>? ?? {};
      final data = payload['data'] as Map<String, dynamic>? ?? payload;
      return NotificationModel.fromJson(data);
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<int> markAllRead() async {
    try {
      final res = await dio.post('/api/notifications/read-all');
      final payload = res.data as Map<String, dynamic>? ?? {};
      final data = payload['data'] as Map<String, dynamic>? ?? {};
      return data['count'] as int? ?? 0;
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<void> deleteNotification(String id) async {
    try {
      await dio.delete('/api/notifications/$id');
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }
}
