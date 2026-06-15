import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_campaign_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class GetCompanyCampaign implements UseCase<CompanyCampaignEntity, GetCompanyCampaignParams> {
  final CompanyDashboardRepository repository;
  const GetCompanyCampaign(this.repository);

  @override
  Future<Either<Failure, CompanyCampaignEntity>> call(GetCompanyCampaignParams params) =>
      repository.getCampaign(params.id);
}

class GetCompanyCampaignParams extends Equatable {
  final String id;
  const GetCompanyCampaignParams(this.id);

  @override
  List<Object?> get props => [id];
}
