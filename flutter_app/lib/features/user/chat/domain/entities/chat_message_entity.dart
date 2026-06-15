import 'package:equatable/equatable.dart';

enum MessageType { text, image, doc }

class ChatMessageEntity extends Equatable {
  final String id;
  final String roomId;
  final String senderId;
  final MessageType type;
  final String content;
  final String? mediaUrl;
  final DateTime createdAt;

  const ChatMessageEntity({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.type,
    required this.content,
    this.mediaUrl,
    required this.createdAt,
  });

  @override
  List<Object?> get props =>
      [id, roomId, senderId, type, content, mediaUrl, createdAt];
}
