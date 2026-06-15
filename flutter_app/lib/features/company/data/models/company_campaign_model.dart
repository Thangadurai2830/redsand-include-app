import '../../domain/entities/company_campaign_entity.dart';
import 'company_dashboard_json.dart';

class CompanyCampaignModel extends CompanyCampaignEntity {
  const CompanyCampaignModel({
    required super.id,
    required super.name,
    required super.status,
    super.type,
    super.targetAudience,
    super.budget,
    super.spent,
    super.startDate,
    super.endDate,
    super.impressions,
    super.clicks,
    super.leads,
    super.createdAt,
  });

  factory CompanyCampaignModel.fromJson(Map<String, dynamic> json) {
    final m = unwrapObject(json);
    return CompanyCampaignModel(
      id: stringValue(m, const ['id', '_id']),
      name: stringValue(m, const ['name', 'title', 'campaign_name']),
      status: stringValue(m, const ['status'], fallback: 'DRAFT'),
      type: m['type'] as String? ?? m['campaignType'] as String?,
      targetAudience: m['targetAudience'] as String? ?? m['target_audience'] as String?,
      budget: (m['budget'] as num?)?.toDouble(),
      spent: (m['spent'] as num?)?.toDouble() ?? (m['amountSpent'] as num?)?.toDouble(),
      startDate: dateTimeValue(m, const ['startDate', 'start_date']),
      endDate: dateTimeValue(m, const ['endDate', 'end_date']),
      impressions: (m['impressions'] as num?)?.toInt(),
      clicks: (m['clicks'] as num?)?.toInt(),
      leads: (m['leads'] as num?)?.toInt() ?? (m['leadsGenerated'] as num?)?.toInt(),
      createdAt: dateTimeValue(m, const ['createdAt', 'created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        if (status.isNotEmpty) 'status': status,
        if (type != null) 'type': type,
        if (targetAudience != null) 'targetAudience': targetAudience,
        if (budget != null) 'budget': budget,
        if (startDate != null) 'startDate': startDate!.toIso8601String(),
        if (endDate != null) 'endDate': endDate!.toIso8601String(),
      };
}
