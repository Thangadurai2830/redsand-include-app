import '../../domain/entities/chat_room_entity.dart';
import 'chat_message_model.dart';
import 'chat_participant_model.dart';

class ChatRoomModel extends ChatRoomEntity {
  const ChatRoomModel({
    required super.id,
    required super.participants,
    super.lastMessage,
    required super.unreadCount,
    required super.updatedAt,
  });

  factory ChatRoomModel.fromJson(Map<String, dynamic> json) {
    final rawParticipants =
        (json['participants'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final rawMessages =
        (json['messages'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    return ChatRoomModel(
      id: json['id'] as String,
      participants:
          rawParticipants.map(ChatParticipantModel.fromJson).toList(),
      lastMessage: rawMessages.isNotEmpty
          ? ChatMessageModel.fromJson({
              ...rawMessages.first,
              'roomId': json['id'],
            })
          : null,
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
