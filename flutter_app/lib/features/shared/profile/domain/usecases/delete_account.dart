import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../repositories/profile_repository.dart';

class DeleteAccount {
  final ProfileRepository repository;

  DeleteAccount(this.repository);

  Future<Either<Failure, void>> call() => repository.deleteAccount();
}
