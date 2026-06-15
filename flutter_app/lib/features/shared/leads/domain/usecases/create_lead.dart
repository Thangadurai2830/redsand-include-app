import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/lead_entity.dart';
import '../repositories/leads_repository.dart';

class CreateLead {
  final LeadsRepository repository;
  CreateLead(this.repository);

  Future<Either<Failure, LeadEntity>> call(String listingId,
      {String? message}) {
    return repository.createLead(listingId, message: message);
  }
}
