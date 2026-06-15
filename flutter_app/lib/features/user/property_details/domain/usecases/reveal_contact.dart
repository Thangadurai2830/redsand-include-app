import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../../core/error/failures.dart';
import '../../../../../../core/usecases/usecase.dart';
import '../repositories/property_details_repository.dart';

class RevealPropertyContact implements UseCase<void, RevealPropertyContactParams> {
  final PropertyDetailsRepository repository;

  RevealPropertyContact(this.repository);

  @override
  Future<Either<Failure, void>> call(RevealPropertyContactParams params) {
    return repository.revealContact(params.listingId);
  }
}

class RevealPropertyContactParams extends Equatable {
  final String listingId;

  const RevealPropertyContactParams({required this.listingId});

  @override
  List<Object?> get props => [listingId];
}
