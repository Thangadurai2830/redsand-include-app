import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/lead_entity.dart';
import '../repositories/leads_repository.dart';

class UpdateLeadStatus {
  final LeadsRepository repository;

  UpdateLeadStatus(this.repository);

  Future<Either<Failure, LeadEntity>> call(String leadId, String status,
      {String? score}) {
    return repository.updateLeadStatus(leadId, status, score: score);
  }
}
