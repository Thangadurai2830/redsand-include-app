import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../entities/revealed_contact_entity.dart';
import '../repositories/contact_repository.dart';

class RevealContact {
  final ContactRepository repository;

  RevealContact(this.repository);

  Future<Either<Failure, RevealedContactEntity>> call(String listingId) {
    return repository.revealContact(listingId);
  }
}
