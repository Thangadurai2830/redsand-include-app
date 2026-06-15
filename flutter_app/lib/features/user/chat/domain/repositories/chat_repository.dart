import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/chat_message_entity.dart';
import '../entities/chat_room_entity.dart';
import '../entities/conversation_entity.dart';

abstract class ChatRepository {
  Future<Either<Failure, String>> getOrCreateRoom(
      String otherUserId, String? listingId);

  Future<Either<Failure, ChatRoomEntity>> getRoomDetails(String roomId);

  Future<Either<Failure, List<ChatRoomEntity>>> getRooms();

  Future<Either<Failure, List<ChatMessageEntity>>> getMessages(
      String roomId, int page);

  Future<Either<Failure, ChatMessageEntity>> sendMessage(
      String roomId, String content, MessageType type);

  Future<Either<Failure, void>> markRead(String roomId);

  Future<Either<Failure, List<ConversationEntity>>> getConversations();

  Future<Either<Failure, void>> blockUser(String userId);

  Future<Either<Failure, void>> unblockUser(String userId);

  Future<Either<Failure, String>> uploadMedia(String filePath);
}
