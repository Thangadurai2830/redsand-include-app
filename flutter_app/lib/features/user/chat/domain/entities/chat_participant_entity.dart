import 'package:equatable/equatable.dart';

class ChatParticipantEntity extends Equatable {
  final String userId;
  final String name;
  final String? avatar;
  final DateTime? lastReadAt;

  const ChatParticipantEntity({
    required this.userId,
    required this.name,
    this.avatar,
    this.lastReadAt,
  });

  @override
  List<Object?> get props => [userId, name, avatar, lastReadAt];
}
