import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../entities/company_campaign_entity.dart';
import '../repositories/company_dashboard_repository.dart';

class UpdateCompanyCampaign implements UseCase<CompanyCampaignEntity, UpdateCompanyCampaignParams> {
  final CompanyDashboardRepository repository;
  const UpdateCompanyCampaign(this.repository);

  @override
  Future<Either<Failure, CompanyCampaignEntity>> call(UpdateCompanyCampaignParams params) =>
      repository.updateCampaign(
        params.id,
        name: params.name,
        status: params.status,
        type: params.type,
        targetAudience: params.targetAudience,
        budget: params.budget,
        startDate: params.startDate,
        endDate: params.endDate,
      );
}

class UpdateCompanyCampaignParams extends Equatable {
  final String id;
  final String? name;
  final String? status;
  final String? type;
  final String? targetAudience;
  final double? budget;
  final DateTime? startDate;
  final DateTime? endDate;

  const UpdateCompanyCampaignParams({
    required this.id,
    this.name,
    this.status,
    this.type,
    this.targetAudience,
    this.budget,
    this.startDate,
    this.endDate,
  });

  @override
  List<Object?> get props => [id, name, status, type, targetAudience, budget, startDate, endDate];
}
