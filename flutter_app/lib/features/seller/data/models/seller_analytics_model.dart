import '../../domain/entities/seller_analytics_entity.dart';
import '../../domain/entities/seller_listing_status.dart';
import 'seller_dashboard_json.dart';

class SellerAnalyticsModel extends SellerAnalyticsEntity {
  const SellerAnalyticsModel({
    required super.totalListings,
    required super.totalInquiries,
    required super.totalViews,
    required super.totalLeads,
    required super.leadConversionRate,
    required super.featuredListings,
    required super.averageResponseMinutes,
    required super.statusBreakdown,
  });

  factory SellerAnalyticsModel.fromJson(Map<String, dynamic> json) {
    final analytics = unwrapObject(json);
    final breakdownSource = normalizeMap(
      analytics['status_breakdown'] ??
          analytics['breakdown'] ??
          analytics['listings_by_status'],
    );

    Map<SellerListingStatus, int> statusCounts = {
      for (final status in SellerListingStatus.values) status: 0,
    };

    for (final status in SellerListingStatus.values) {
      final raw =
          breakdownSource[status.name] ?? analytics['${status.name}_count'];
      final parsed = _parseInt(raw);
      if (parsed != null) statusCounts[status] = parsed;
    }

    return SellerAnalyticsModel(
      totalListings:
          intValue(analytics, const ['total_listings', 'listings_count']),
      totalInquiries: intValue(analytics,
          const ['total_inquiries', 'inquiries_count', 'leads_count']),
      totalViews:
          intValue(analytics, const ['total_views', 'views', 'monthly_views']),
      totalLeads: intValue(analytics, const ['total_leads', 'leads']),
      leadConversionRate: doubleValue(
          analytics, const ['lead_conversion_rate', 'conversion_rate']),
      featuredListings:
          intValue(analytics, const ['featured_listings', 'featured_count']),
      averageResponseMinutes: intValue(analytics,
          const ['average_response_minutes', 'avg_response_minutes']),
      statusBreakdown: statusCounts,
    );
  }

  static int? _parseInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }
}
