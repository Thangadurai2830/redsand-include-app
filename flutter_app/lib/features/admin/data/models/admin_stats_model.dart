import '../../domain/entities/admin_stats_entity.dart';
import 'admin_json_helpers.dart';

class AdminDashboardStatsModel extends AdminDashboardStatsEntity {
  const AdminDashboardStatsModel({
    required super.totalUsers,
    required super.activeUsers,
    required super.totalListings,
    required super.pendingListings,
    required super.activeListings,
    required super.pendingModeration,
  });

  factory AdminDashboardStatsModel.fromJson(Map<String, dynamic> json) {
    final m = unwrapObject(json);
    final usersMap = normalizeMap(m['users']);
    final listingsMap = normalizeMap(m['listings']);
    final moderationMap = normalizeMap(m['moderation']);

    return AdminDashboardStatsModel(
      totalUsers: intVal(usersMap, const ['total']),
      activeUsers: intVal(usersMap, const ['active']),
      totalListings: intVal(listingsMap, const ['total']),
      pendingListings: intVal(listingsMap, const ['pending']),
      activeListings: intVal(listingsMap, const ['active']),
      pendingModeration: intVal(moderationMap, const ['pending']),
    );
  }
}

int _groupCount(Map<String, dynamic> json) {
  final countMap = json['_count'];
  if (countMap is Map<String, dynamic>) {
    return intVal(countMap, const ['_all', 'count']);
  }
  return intVal(json, const ['count', '_count']);
}

class AdminPlatformStatsModel extends AdminPlatformStatsEntity {
  const AdminPlatformStatsModel({
    required super.usersByRole,
    required super.listingsByStatus,
    required super.listingsByPurpose,
  });

  factory AdminPlatformStatsModel.fromJson(Map<String, dynamic> json) {
    final m = unwrapObject(json);

    List<GroupCount> parseGroup(dynamic raw, String labelKey) {
      if (raw is! List) return [];
      return raw
          .whereType<Map>()
          .map(normalizeMap)
          .map((item) => GroupCount(
                label: strVal(item, [labelKey]),
                count: _groupCount(item),
              ))
          .toList();
    }

    return AdminPlatformStatsModel(
      usersByRole: parseGroup(m['usersByRole'], 'role'),
      listingsByStatus: parseGroup(m['listingsByStatus'], 'status'),
      listingsByPurpose: parseGroup(m['listingsByPurpose'], 'purpose'),
    );
  }
}
