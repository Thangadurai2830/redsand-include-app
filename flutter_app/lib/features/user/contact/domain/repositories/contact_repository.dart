import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/contact_history_entity.dart';
import '../entities/revealed_contact_entity.dart';

abstract class ContactRepository {
  Future<Either<Failure, RevealedContactEntity>> revealContact(String listingId);
  Future<Either<Failure, String>> sendEnquiry(String listingId, {String? message});
  Future<Either<Failure, List<ContactHistoryEntity>>> getContactHistory({
    int page,
    int limit,
    String? type,
  });
}
