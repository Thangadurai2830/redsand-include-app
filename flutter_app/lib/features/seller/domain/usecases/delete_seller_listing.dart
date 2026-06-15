import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../repositories/seller_dashboard_repository.dart';

class DeleteSellerListing implements UseCase<void, String> {
  final SellerDashboardRepository repository;

  DeleteSellerListing(this.repository);

  @override
  Future<Either<Failure, void>> call(String listingId) {
    return repository.deleteListing(listingId);
  }
}
