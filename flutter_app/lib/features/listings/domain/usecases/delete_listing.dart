import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/listings_repository.dart';

class DeleteListing extends UseCase<void, String> {
  final ListingsRepository repository;

  DeleteListing(this.repository);

  @override
  Future<Either<Failure, void>> call(String params) =>
      repository.deleteListing(params);
}
