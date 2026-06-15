import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../domain/entities/chat_message_entity.dart';
import '../../domain/entities/chat_room_entity.dart';
import '../../domain/entities/conversation_entity.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_remote_data_source.dart';

class ChatRepositoryImpl implements ChatRepository {
  final ChatRemoteDataSource remoteDataSource;

  ChatRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, String>> getOrCreateRoom(
      String otherUserId, String? listingId) async {
    try {
      return Right(
          await remoteDataSource.getOrCreateRoom(otherUserId, listingId));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, ChatRoomEntity>> getRoomDetails(
      String roomId) async {
    try {
      return Right(await remoteDataSource.getRoomDetails(roomId));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<ChatRoomEntity>>> getRooms() async {
    try {
      return Right(await remoteDataSource.getRooms());
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<ChatMessageEntity>>> getMessages(
      String roomId, int page) async {
    try {
      return Right(await remoteDataSource.getMessages(roomId, page));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, ChatMessageEntity>> sendMessage(
      String roomId, String content, MessageType type) async {
    try {
      return Right(
          await remoteDataSource.sendMessage(roomId, content, type));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> markRead(String roomId) async {
    try {
      await remoteDataSource.markRead(roomId);
      return const Right(null);
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<ConversationEntity>>>
      getConversations() async {
    try {
      return Right(await remoteDataSource.getConversations());
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> blockUser(String userId) async {
    try {
      await remoteDataSource.blockUser(userId);
      return const Right(null);
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> unblockUser(String userId) async {
    try {
      await remoteDataSource.unblockUser(userId);
      return const Right(null);
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> uploadMedia(String filePath) async {
    try {
      return Right(await remoteDataSource.uploadMedia(filePath));
    } on NetworkFailure catch (f) {
      return Left(f);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }
}
