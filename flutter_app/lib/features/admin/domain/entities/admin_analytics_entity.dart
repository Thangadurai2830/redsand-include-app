import 'package:equatable/equatable.dart';

class AdminAnalyticsEntity extends Equatable {
  final int totalUsers;
  final int totalListings;
  final int pendingListings;
  final int flaggedListings;
  final int totalInquiries;
  final int activeUsers;

  const AdminAnalyticsEntity({
    required this.totalUsers,
    required this.totalListings,
    required this.pendingListings,
    required this.flaggedListings,
    required this.totalInquiries,
    required this.activeUsers,
  });

  @override
  List<Object?> get props => [
        totalUsers,
        totalListings,
        pendingListings,
        flaggedListings,
        totalInquiries,
        activeUsers,
      ];
}
