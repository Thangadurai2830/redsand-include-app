import '../../domain/entities/chat_participant_entity.dart';

class ChatParticipantModel extends ChatParticipantEntity {
  const ChatParticipantModel({
    required super.userId,
    required super.name,
    super.avatar,
    super.lastReadAt,
  });

  factory ChatParticipantModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? json;
    return ChatParticipantModel(
      userId: (user['id'] ?? json['userId']) as String,
      name: user['name'] as String? ?? '',
      avatar: user['avatar'] as String?,
      lastReadAt: json['lastReadAt'] != null
          ? DateTime.tryParse(json['lastReadAt'] as String)
          : null,
    );
  }
}
