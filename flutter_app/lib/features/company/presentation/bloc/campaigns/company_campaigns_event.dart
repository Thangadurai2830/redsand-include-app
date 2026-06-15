part of 'company_campaigns_bloc.dart';

abstract class CompanyCampaignsEvent extends Equatable {
  const CompanyCampaignsEvent();
  @override
  List<Object?> get props => [];
}

class CompanyCampaignsLoadRequested extends CompanyCampaignsEvent {
  const CompanyCampaignsLoadRequested();
}

class CompanyCampaignDetailRequested extends CompanyCampaignsEvent {
  final String id;
  const CompanyCampaignDetailRequested(this.id);
  @override
  List<Object?> get props => [id];
}

class CompanyCampaignCreateRequested extends CompanyCampaignsEvent {
  final String name;
  final String? type;
  final String? targetAudience;
  final double? budget;
  final DateTime? startDate;
  final DateTime? endDate;

  const CompanyCampaignCreateRequested({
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

class CompanyCampaignUpdateRequested extends CompanyCampaignsEvent {
  final String id;
  final String? name;
  final String? status;
  final String? type;
  final String? targetAudience;
  final double? budget;
  final DateTime? startDate;
  final DateTime? endDate;

  const CompanyCampaignUpdateRequested({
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
