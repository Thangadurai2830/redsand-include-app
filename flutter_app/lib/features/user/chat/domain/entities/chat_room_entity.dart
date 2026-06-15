import 'package:equatable/equatable.dart';

import 'chat_message_entity.dart';
import 'chat_participant_entity.dart';

class ChatRoomEntity extends Equatable {
  final String id;
  final List<ChatParticipantEntity> participants;
  final ChatMessageEntity? lastMessage;
  final int unreadCount;
  final DateTime updatedAt;

  const ChatRoomEntity({
    required this.id,
    required this.participants,
    this.lastMessage,
    required this.unreadCount,
    required this.updatedAt,
  });

  @override
  List<Object?> get props =>
      [id, participants, lastMessage, unreadCount, updatedAt];
}
