import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../repositories/chat_repository.dart';

class UnblockUser extends UseCase<void, String> {
  final ChatRepository repository;

  UnblockUser(this.repository);

  @override
  Future<Either<Failure, void>> call(String params) =>
      repository.unblockUser(params);
}
