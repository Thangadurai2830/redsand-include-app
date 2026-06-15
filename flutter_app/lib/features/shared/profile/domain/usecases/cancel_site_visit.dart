import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../repositories/profile_repository.dart';

class CancelSiteVisit {
  final ProfileRepository repository;

  CancelSiteVisit(this.repository);

  Future<Either<Failure, void>> call(String visitId) =>
      repository.cancelSiteVisit(visitId);
}
