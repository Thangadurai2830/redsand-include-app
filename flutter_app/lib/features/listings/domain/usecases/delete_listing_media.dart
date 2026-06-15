import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/listings_repository.dart';

class DeleteListingMediaUseCase extends UseCase<void, String> {
  final ListingsRepository repository;

  DeleteListingMediaUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String params) =>
      repository.deleteListingMedia(params);
}
