import 'package:equatable/equatable.dart';

import '../../domain/entities/chat_message_entity.dart';

abstract class ChatEvent extends Equatable {
  const ChatEvent();

  @override
  List<Object?> get props => [];
}

// ── Room setup ────────────────────────────────────────────────────────────────

class ChatRoomOpened extends ChatEvent {
  final String otherUserId;
  final String? listingId;
  final String otherUserName;
  final String? otherUserAvatar;

  const ChatRoomOpened({
    required this.otherUserId,
    this.listingId,
    required this.otherUserName,
    this.otherUserAvatar,
  });

  @override
  List<Object?> get props =>
      [otherUserId, listingId, otherUserName, otherUserAvatar];
}

class ChatRoomByIdOpened extends ChatEvent {
  final String roomId;
  final String? otherUserId;
  final String otherUserName;
  final String? otherUserAvatar;

  const ChatRoomByIdOpened({
    required this.roomId,
    this.otherUserId,
    required this.otherUserName,
    this.otherUserAvatar,
  });

  @override
  List<Object?> get props => [roomId, otherUserId, otherUserName, otherUserAvatar];
}

class ChatRoomClosed extends ChatEvent {
  const ChatRoomClosed();
}

// ── Messages ──────────────────────────────────────────────────────────────────

class ChatMessageSent extends ChatEvent {
  final String content;
  final MessageType type;

  const ChatMessageSent({
    required this.content,
    this.type = MessageType.text,
  });

  @override
  List<Object?> get props => [content, type];
}

class ChatMoreMessagesRequested extends ChatEvent {
  const ChatMoreMessagesRequested();
}

// ── Media ─────────────────────────────────────────────────────────────────────

class ChatMediaUploaded extends ChatEvent {
  final String filePath;

  const ChatMediaUploaded({required this.filePath});

  @override
  List<Object?> get props => [filePath];
}

// ── Typing ────────────────────────────────────────────────────────────────────

class ChatTypingStarted extends ChatEvent {
  const ChatTypingStarted();
}

// ── Block ─────────────────────────────────────────────────────────────────────

class ChatUserBlocked extends ChatEvent {
  final String userId;

  const ChatUserBlocked({required this.userId});

  @override
  List<Object?> get props => [userId];
}

class ChatUserUnblocked extends ChatEvent {
  final String userId;

  const ChatUserUnblocked({required this.userId});

  @override
  List<Object?> get props => [userId];
}

// ── WebSocket inbound ─────────────────────────────────────────────────────────

class ChatSocketMessageReceived extends ChatEvent {
  final Map<String, dynamic> data;

  const ChatSocketMessageReceived({required this.data});

  @override
  List<Object?> get props => [data];
}

class ChatSocketMessagesRead extends ChatEvent {
  final Map<String, dynamic> data;

  const ChatSocketMessagesRead({required this.data});

  @override
  List<Object?> get props => [data];
}

class ChatSocketTypingReceived extends ChatEvent {
  final Map<String, dynamic> data;

  const ChatSocketTypingReceived({required this.data});

  @override
  List<Object?> get props => [data];
}
