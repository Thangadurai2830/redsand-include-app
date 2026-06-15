import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../repositories/chat_repository.dart';

class UploadChatMedia extends UseCase<String, String> {
  final ChatRepository repository;

  UploadChatMedia(this.repository);

  @override
  Future<Either<Failure, String>> call(String params) =>
      repository.uploadMedia(params);
}
