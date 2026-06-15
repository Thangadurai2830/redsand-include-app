import '../../domain/entities/conversation_entity.dart';
import 'chat_message_model.dart';

class ConversationModel extends ConversationEntity {
  const ConversationModel({
    required super.roomId,
    required super.otherUserId,
    required super.otherUserName,
    super.otherUserAvatar,
    super.lastMessage,
    required super.unreadCount,
    required super.updatedAt,
  });

  factory ConversationModel.fromJson(
      Map<String, dynamic> json, String currentUserId) {
    final participants =
        (json['participants'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    final other = participants.firstWhere(
      (p) {
        final user = p['user'] as Map<String, dynamic>? ?? p;
        return (user['id'] ?? p['userId']) != currentUserId;
      },
      orElse: () => <String, dynamic>{},
    );

    final otherUser =
        other['user'] as Map<String, dynamic>? ?? other;
    final otherUserId =
        (otherUser['id'] ?? other['userId'] ?? '') as String;
    final otherUserName = (otherUser['name'] ?? '') as String;
    final otherUserAvatar = otherUser['avatar'] as String?;

    // The conversations API returns `lastMessage` as a flat object.
    // The rooms API returns `messages` as a list — handle both shapes.
    final rawLastMessage = json['lastMessage'] as Map<String, dynamic>?;
    final rawMessages =
        (json['messages'] as List?)?.cast<Map<String, dynamic>>();

    ChatMessageModel? lastMessage;
    if (rawLastMessage != null) {
      lastMessage = ChatMessageModel.fromJson({
        ...rawLastMessage,
        'roomId': json['id'],
      });
    } else if (rawMessages != null && rawMessages.isNotEmpty) {
      lastMessage = ChatMessageModel.fromJson({
        ...rawMessages.first,
        'roomId': json['id'],
      });
    }

    return ConversationModel(
      roomId: json['id'] as String,
      otherUserId: otherUserId,
      otherUserName: otherUserName,
      otherUserAvatar: otherUserAvatar,
      lastMessage: lastMessage,
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
