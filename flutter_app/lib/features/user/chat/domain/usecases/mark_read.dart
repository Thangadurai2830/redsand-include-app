import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../repositories/chat_repository.dart';

class MarkRead extends UseCase<void, String> {
  final ChatRepository repository;

  MarkRead(this.repository);

  @override
  Future<Either<Failure, void>> call(String params) =>
      repository.markRead(params);
}
