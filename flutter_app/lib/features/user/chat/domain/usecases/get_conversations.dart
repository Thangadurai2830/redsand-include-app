import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/conversation_entity.dart';
import '../repositories/chat_repository.dart';

class GetConversations
    extends UseCase<List<ConversationEntity>, NoParams> {
  final ChatRepository repository;

  GetConversations(this.repository);

  @override
  Future<Either<Failure, List<ConversationEntity>>> call(NoParams params) =>
      repository.getConversations();
}
