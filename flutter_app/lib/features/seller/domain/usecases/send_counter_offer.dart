import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/create_listing_params.dart';
import '../entities/seller_lead_entity.dart';
import '../repositories/seller_dashboard_repository.dart';

class SendCounterOffer
    implements UseCase<SellerLeadEntity, CounterOfferParams> {
  final SellerDashboardRepository repository;

  SendCounterOffer(this.repository);

  @override
  Future<Either<Failure, SellerLeadEntity>> call(CounterOfferParams params) {
    return repository.sendCounterOffer(params);
  }
}
