import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../repositories/contact_repository.dart';

class SendEnquiry {
  final ContactRepository repository;

  SendEnquiry(this.repository);

  Future<Either<Failure, String>> call(String listingId, {String? message}) {
    return repository.sendEnquiry(listingId, message: message);
  }
}
