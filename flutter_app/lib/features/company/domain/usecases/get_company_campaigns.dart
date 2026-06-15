import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_campaign_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class GetCompanyCampaigns implements UseCase<List<CompanyCampaignEntity>, NoParams> {
  final CompanyDashboardRepository repository;
  const GetCompanyCampaigns(this.repository);

  @override
  Future<Either<Failure, List<CompanyCampaignEntity>>> call(NoParams params) =>
      repository.getCampaigns();
}
