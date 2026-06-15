import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/lead_entity.dart';
import '../repositories/leads_repository.dart';

class AssignLead {
  final LeadsRepository repository;

  AssignLead(this.repository);

  Future<Either<Failure, LeadEntity>> call(String leadId, String agentId) {
    return repository.assignLead(leadId, agentId);
  }
}
