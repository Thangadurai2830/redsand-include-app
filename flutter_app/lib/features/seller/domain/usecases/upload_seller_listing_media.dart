import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/create_listing_params.dart';
import '../entities/seller_listing_detail_entity.dart';
import '../repositories/seller_dashboard_repository.dart';

class UploadSellerListingMedia
    implements UseCase<SellerListingDetailEntity, UploadListingMediaParams> {
  final SellerDashboardRepository repository;

  UploadSellerListingMedia(this.repository);

  @override
  Future<Either<Failure, SellerListingDetailEntity>> call(
      UploadListingMediaParams params) {
    return repository.uploadListingMedia(params);
  }
}
