import '../../domain/entities/chat_message_entity.dart';

class ChatMessageModel extends ChatMessageEntity {
  const ChatMessageModel({
    required super.id,
    required super.roomId,
    required super.senderId,
    required super.type,
    required super.content,
    super.mediaUrl,
    required super.createdAt,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id'] as String,
      roomId: json['roomId'] as String? ?? '',
      senderId: json['senderId'] as String,
      type: _parseType(json['type'] as String?),
      content: json['content'] as String? ?? '',
      mediaUrl: json['mediaUrl'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  static MessageType _parseType(String? raw) {
    switch (raw) {
      case 'IMAGE':
        return MessageType.image;
      case 'DOC':
        return MessageType.doc;
      default:
        return MessageType.text;
    }
  }
}
