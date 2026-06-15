import '../../domain/entities/admin_analytics_entity.dart';
import 'admin_dashboard_json.dart';

class AdminAnalyticsModel extends AdminAnalyticsEntity {
  const AdminAnalyticsModel({
    required super.totalUsers,
    required super.totalListings,
    required super.pendingListings,
    required super.flaggedListings,
    required super.totalInquiries,
    required super.activeUsers,
  });

  factory AdminAnalyticsModel.fromJson(Map<String, dynamic> json) {
    final analytics = unwrapObject(json);
    return AdminAnalyticsModel(
      totalUsers: intValue(analytics, const ['total_users', 'users_count']),
      totalListings:
          intValue(analytics, const ['total_listings', 'listings_count']),
      pendingListings:
          intValue(analytics, const ['pending_listings', 'pending_count']),
      flaggedListings:
          intValue(analytics, const ['flagged_listings', 'flagged_count']),
      totalInquiries:
          intValue(analytics, const ['total_inquiries', 'inquiries_count']),
      activeUsers: intValue(analytics, const ['active_users', 'active_count']),
    );
  }
}
