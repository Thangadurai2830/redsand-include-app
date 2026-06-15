import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/create_listing_params.dart';
import '../repositories/seller_dashboard_repository.dart';

class DeleteSellerListingMedia
    implements UseCase<void, DeleteListingMediaParams> {
  final SellerDashboardRepository repository;

  DeleteSellerListingMedia(this.repository);

  @override
  Future<Either<Failure, void>> call(DeleteListingMediaParams params) {
    return repository.deleteListingMedia(params);
  }
}
