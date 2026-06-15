import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/seller_lead_entity.dart';
import '../repositories/seller_dashboard_repository.dart';

class GetSellerLeads implements UseCase<List<SellerLeadEntity>, NoParams> {
  final SellerDashboardRepository repository;

  GetSellerLeads(this.repository);

  @override
  Future<Either<Failure, List<SellerLeadEntity>>> call(NoParams params) {
    return repository.getLeads();
  }
}
