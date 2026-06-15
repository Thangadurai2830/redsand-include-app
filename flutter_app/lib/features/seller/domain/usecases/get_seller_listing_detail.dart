import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/seller_listing_detail_entity.dart';
import '../repositories/seller_dashboard_repository.dart';

class GetSellerListingDetail
    implements UseCase<SellerListingDetailEntity, String> {
  final SellerDashboardRepository repository;

  GetSellerListingDetail(this.repository);

  @override
  Future<Either<Failure, SellerListingDetailEntity>> call(String listingId) {
    return repository.getListingDetail(listingId);
  }
}
