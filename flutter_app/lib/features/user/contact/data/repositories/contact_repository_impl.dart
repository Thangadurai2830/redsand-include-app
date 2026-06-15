import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../domain/entities/contact_history_entity.dart';
import '../../domain/entities/revealed_contact_entity.dart';
import '../../domain/repositories/contact_repository.dart';
import '../datasources/contact_remote_data_source.dart';

class ContactRepositoryImpl implements ContactRepository {
  final ContactRemoteDataSource remoteDataSource;

  ContactRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, RevealedContactEntity>> revealContact(
      String listingId) async {
    try {
      final result = await remoteDataSource.revealContact(listingId);
      return Right(result);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> sendEnquiry(String listingId,
      {String? message}) async {
    try {
      final result =
          await remoteDataSource.sendEnquiry(listingId, message: message);
      return Right(result);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<ContactHistoryEntity>>> getContactHistory({
    int page = 1,
    int limit = 20,
    String? type,
  }) async {
    try {
      final result = await remoteDataSource.getContactHistory(
          page: page, limit: limit, type: type);
      return Right(result);
    } catch (e) {
      return Left(ParseFailure(message: e.toString()));
    }
  }
}
