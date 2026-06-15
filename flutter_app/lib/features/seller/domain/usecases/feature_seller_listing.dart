import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../repositories/seller_dashboard_repository.dart';

class FeatureSellerListing {
  final SellerDashboardRepository repository;

  FeatureSellerListing(this.repository);

  Future<Either<Failure, void>> call(String listingId) {
    return repository.featureListing(listingId);
  }
}
