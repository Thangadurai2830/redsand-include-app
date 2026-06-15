import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/chat_message_entity.dart';
import '../repositories/chat_repository.dart';

class GetMessagesParams extends Equatable {
  final String roomId;
  final int page;

  const GetMessagesParams({required this.roomId, this.page = 1});

  @override
  List<Object?> get props => [roomId, page];
}

class GetMessages extends UseCase<List<ChatMessageEntity>, GetMessagesParams> {
  final ChatRepository repository;

  GetMessages(this.repository);

  @override
  Future<Either<Failure, List<ChatMessageEntity>>> call(
          GetMessagesParams params) =>
      repository.getMessages(params.roomId, params.page);
}
