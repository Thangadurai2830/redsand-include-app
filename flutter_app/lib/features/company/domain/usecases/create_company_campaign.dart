import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_campaign_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class CreateCompanyCampaign implements UseCase<CompanyCampaignEntity, CreateCompanyCampaignParams> {
  final CompanyDashboardRepository repository;
  const CreateCompanyCampaign(this.repository);

  @override
  Future<Either<Failure, CompanyCampaignEntity>> call(CreateCompanyCampaignParams params) =>
      repository.createCampaign(
        name: params.name,
        type: params.type,
        targetAudience: params.targetAudience,
        budget: params.budget,
        startDate: params.startDate,
        endDate: params.endDate,
      );
}

class CreateCompanyCampaignParams extends Equatable {
  final String name;
  final String? type;
  final String? targetAudience;
  final double? budget;
  final DateTime? startDate;
  final DateTime? endDate;

  const CreateCompanyCampaignParams({
    required this.name,
    this.type,
    this.targetAudience,
    this.budget,
    this.startDate,
    this.endDate,
  });

  @override
  List<Object?> get props => [name, type, targetAudience, budget, startDate, endDate];
}
