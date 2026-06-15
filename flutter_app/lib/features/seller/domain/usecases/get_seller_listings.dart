import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/seller_listing_entity.dart';
import '../repositories/seller_dashboard_repository.dart';

class GetSellerListings
    implements UseCase<List<SellerListingEntity>, NoParams> {
  final SellerDashboardRepository repository;

  GetSellerListings(this.repository);

  @override
  Future<Either<Failure, List<SellerListingEntity>>> call(NoParams params) {
    return repository.getListings();
  }
}
