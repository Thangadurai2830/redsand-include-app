import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/chat_message_entity.dart';
import '../repositories/chat_repository.dart';

class SendMessageParams extends Equatable {
  final String roomId;
  final String content;
  final MessageType type;

  const SendMessageParams({
    required this.roomId,
    required this.content,
    this.type = MessageType.text,
  });

  @override
  List<Object?> get props => [roomId, content, type];
}

class SendMessage extends UseCase<ChatMessageEntity, SendMessageParams> {
  final ChatRepository repository;

  SendMessage(this.repository);

  @override
  Future<Either<Failure, ChatMessageEntity>> call(SendMessageParams params) =>
      repository.sendMessage(params.roomId, params.content, params.type);
}
