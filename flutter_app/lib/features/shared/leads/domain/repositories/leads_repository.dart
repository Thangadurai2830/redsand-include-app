import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/lead_entity.dart';

abstract class LeadsRepository {
  Future<Either<Failure, LeadEntity>> createLead(String listingId,
      {String? message});
  Future<Either<Failure, LeadEntity>> assignLead(
      String leadId, String agentId);
  Future<Either<Failure, LeadEntity>> updateLeadStatus(
      String leadId, String status, {String? score});
}
