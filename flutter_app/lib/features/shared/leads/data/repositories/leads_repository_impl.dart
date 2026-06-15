import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../domain/entities/lead_entity.dart';
import '../../domain/repositories/leads_repository.dart';
import '../datasources/leads_remote_data_source.dart';

class LeadsRepositoryImpl implements LeadsRepository {
  final LeadsRemoteDataSource remoteDataSource;

  LeadsRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, LeadEntity>> createLead(String listingId,
      {String? message}) async {
    try {
      final result =
          await remoteDataSource.createLead(listingId, message: message);
      return Right(result);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, LeadEntity>> assignLead(
      String leadId, String agentId) async {
    try {
      final result = await remoteDataSource.assignLead(leadId, agentId);
      return Right(result);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, LeadEntity>> updateLeadStatus(
      String leadId, String status, {String? score}) async {
    try {
      final result = await remoteDataSource.updateLeadStatus(leadId, status,
          score: score);
      return Right(result);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }
}
