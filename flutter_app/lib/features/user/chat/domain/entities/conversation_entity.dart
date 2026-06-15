import 'package:equatable/equatable.dart';

import 'chat_message_entity.dart';

class ConversationEntity extends Equatable {
  final String roomId;
  final String otherUserId;
  final String otherUserName;
  final String? otherUserAvatar;
  final ChatMessageEntity? lastMessage;
  final int unreadCount;
  final DateTime updatedAt;

  const ConversationEntity({
    required this.roomId,
    required this.otherUserId,
    required this.otherUserName,
    this.otherUserAvatar,
    this.lastMessage,
    required this.unreadCount,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        roomId,
        otherUserId,
        otherUserName,
        otherUserAvatar,
        lastMessage,
        unreadCount,
        updatedAt,
      ];
}
