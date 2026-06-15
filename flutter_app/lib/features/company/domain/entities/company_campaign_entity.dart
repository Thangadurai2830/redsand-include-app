import 'package:equatable/equatable.dart';

class CompanyCampaignEntity extends Equatable {
  final String id;
  final String name;
  final String status;
  final String? type;
  final String? targetAudience;
  final double? budget;
  final double? spent;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? impressions;
  final int? clicks;
  final int? leads;
  final DateTime? createdAt;

  const CompanyCampaignEntity({
    required this.id,
    required this.name,
    required this.status,
    this.type,
    this.targetAudience,
    this.budget,
    this.spent,
    this.startDate,
    this.endDate,
    this.impressions,
    this.clicks,
    this.leads,
    this.createdAt,
  });

  @override
  List<Object?> get props => [
        id, name, status, type, targetAudience, budget, spent,
        startDate, endDate, impressions, clicks, leads, createdAt,
      ];
}
