import 'dart:io';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/chat_message_entity.dart';
import '../../domain/entities/chat_room_entity.dart';
import '../../domain/entities/conversation_entity.dart';
import '../models/chat_message_model.dart';
import '../models/chat_room_model.dart';
import '../models/conversation_model.dart';
import '../../../../../core/error/error_handler.dart';

abstract class ChatRemoteDataSource {
  Future<String> getOrCreateRoom(String otherUserId, String? listingId);
  Future<ChatRoomEntity> getRoomDetails(String roomId);
  Future<List<ChatRoomEntity>> getRooms();
  Future<List<ChatMessageEntity>> getMessages(String roomId, int page);
  Future<ChatMessageEntity> sendMessage(
      String roomId, String content, MessageType type);
  Future<void> markRead(String roomId);
  Future<List<ConversationEntity>> getConversations();
  Future<void> blockUser(String userId);
  Future<void> unblockUser(String userId);
  Future<String> uploadMedia(String filePath);
}

class ChatRemoteDataSourceImpl implements ChatRemoteDataSource {
  final Dio dio;
  final SharedPreferences sharedPreferences;

  ChatRemoteDataSourceImpl({
    required this.dio,
    required this.sharedPreferences,
  });

  String get _currentUserId =>
      sharedPreferences.getString('userId') ?? '';

  @override
  Future<String> getOrCreateRoom(
      String otherUserId, String? listingId) async {
    try {
      final body = <String, dynamic>{'participantId': otherUserId};
      if (listingId != null) body['listingId'] = listingId;
      final res = await dio.post('/api/chat/rooms', data: body);
      final data = _unwrap(res.data);
      return data['id'] as String;
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<ChatRoomEntity> getRoomDetails(String roomId) async {
    try {
      final res = await dio.get('/api/chat/rooms/$roomId');
      return ChatRoomModel.fromJson(_unwrap(res.data));
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<List<ChatRoomEntity>> getRooms() async {
    final res = await dio.get('/api/chat/rooms');
    return _extractList(res.data)
        .map((j) => ChatRoomModel.fromJson(j))
        .toList();
  }

  @override
  Future<List<ChatMessageEntity>> getMessages(String roomId, int page) async {
    final res = await dio.get(
      '/api/chat/rooms/$roomId/messages',
      queryParameters: {'page': page, 'limit': 50},
    );
    return _extractList(res.data)
        .map((j) => ChatMessageModel.fromJson({...j, 'roomId': roomId}))
        .toList();
  }

  @override
  Future<ChatMessageEntity> sendMessage(
      String roomId, String content, MessageType type) async {
    try {
      final res = await dio.post(
        '/api/chat/rooms/$roomId/messages',
        data: {'content': content, 'type': _typeToString(type)},
      );
      return ChatMessageModel.fromJson({
        ..._unwrap(res.data),
        'roomId': roomId,
      });
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<void> markRead(String roomId) async {
    try {
      await dio.post('/api/chat/rooms/$roomId/read');
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<List<ConversationEntity>> getConversations() async {
    final res = await dio.get('/api/chat/conversations');
    final currentUserId = _currentUserId;
    return _extractList(res.data)
        .map((j) => ConversationModel.fromJson(j, currentUserId))
        .toList();
  }

  @override
  Future<void> blockUser(String userId) async {
    try {
      await dio.post('/api/chat/block', data: {'userId': userId});
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<void> unblockUser(String userId) async {
    try {
      await dio.delete('/api/chat/block/$userId');
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  @override
  Future<String> uploadMedia(String filePath) async {
    try {
      final file = await MultipartFile.fromFile(filePath,
          filename: File(filePath).uri.pathSegments.last);
      final form = FormData.fromMap({'file': file});
      final res = await dio.post('/api/chat/upload-media', data: form);
      final data = _unwrap(res.data);
      return data['url'] as String;
    } on DioException catch (e) {
      throw dioFailure(e);
    }
  }

  // ── helpers ──────────────────────────────────────────────────────────────────

  Map<String, dynamic> _unwrap(Object? payload) {
    if (payload is Map<String, dynamic>) {
      return (payload['data'] ?? payload['room'] ?? payload['message'] ??
              payload) as Map<String, dynamic>;
    }
    return const {};
  }

  List<Map<String, dynamic>> _extractList(Object? payload) {
    if (payload is List) {
      return payload.whereType<Map<String, dynamic>>().toList();
    }
    if (payload is Map<String, dynamic>) {
      final candidate = payload['data'] ?? payload['rooms'] ??
          payload['messages'] ?? payload['conversations'] ?? payload['items'];
      if (candidate is List) {
        return candidate.whereType<Map<String, dynamic>>().toList();
      }
    }
    return const [];
  }

  String _typeToString(MessageType type) {
    switch (type) {
      case MessageType.image:
        return 'IMAGE';
      case MessageType.doc:
        return 'DOC';
      default:
        return 'TEXT';
    }
  }
}
