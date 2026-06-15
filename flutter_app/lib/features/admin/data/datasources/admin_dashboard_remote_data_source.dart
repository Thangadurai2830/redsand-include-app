import '../models/admin_analytics_model.dart';
import '../models/admin_user_model.dart';

abstract class AdminDashboardRemoteDataSource {
  Future<List<AdminUserModel>> getUsers();
  Future<AdminAnalyticsModel> getAnalytics();
  Future<void> toggleUserStatus(String userId, bool isActive);
}
