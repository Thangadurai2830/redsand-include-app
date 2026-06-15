import 'package:equatable/equatable.dart';

class AdminDashboardStatsEntity extends Equatable {
  final int totalUsers;
  final int activeUsers;
  final int totalListings;
  final int pendingListings;
  final int activeListings;
  final int pendingModeration;

  const AdminDashboardStatsEntity({
    required this.totalUsers,
    required this.activeUsers,
    required this.totalListings,
    required this.pendingListings,
    required this.activeListings,
    required this.pendingModeration,
  });

  @override
  List<Object?> get props => [totalUsers, activeUsers, totalListings, pendingListings, activeListings, pendingModeration];
}

class GroupCount extends Equatable {
  final String label;
  final int count;

  const GroupCount({required this.label, required this.count});

  @override
  List<Object?> get props => [label, count];
}

class AdminPlatformStatsEntity extends Equatable {
  final List<GroupCount> usersByRole;
  final List<GroupCount> listingsByStatus;
  final List<GroupCount> listingsByPurpose;

  const AdminPlatformStatsEntity({
    required this.usersByRole,
    required this.listingsByStatus,
    required this.listingsByPurpose,
  });

  @override
  List<Object?> get props => [usersByRole, listingsByStatus, listingsByPurpose];
}
