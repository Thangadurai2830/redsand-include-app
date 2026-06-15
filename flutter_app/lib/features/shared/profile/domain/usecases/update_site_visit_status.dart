import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/site_visit_record.dart';
import '../repositories/profile_repository.dart';

class UpdateSiteVisitStatus {
  final ProfileRepository repository;

  UpdateSiteVisitStatus(this.repository);

  Future<Either<Failure, SiteVisitRecord>> call(
          String visitId, String status) =>
      repository.updateSiteVisitStatus(visitId, status);
}
