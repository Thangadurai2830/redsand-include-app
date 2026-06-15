import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/seller_buyer_inquiry_entity.dart';
import '../repositories/seller_dashboard_repository.dart';

class GetSellerInquiries
    implements UseCase<List<SellerBuyerInquiryEntity>, NoParams> {
  final SellerDashboardRepository repository;

  GetSellerInquiries(this.repository);

  @override
  Future<Either<Failure, List<SellerBuyerInquiryEntity>>> call(
      NoParams params) {
    return repository.getInquiries();
  }
}
