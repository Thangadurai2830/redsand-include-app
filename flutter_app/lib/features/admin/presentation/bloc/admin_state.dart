part of 'admin_bloc.dart';

enum AdminStatus { initial, loading, success, failure }

class AdminState extends Equatable {
  final AdminStatus dashboardStatus;
  final AdminDashboardStatsEntity? dashboardStats;

  final AdminStatus platformStatsStatus;
  final AdminPlatformStatsEntity? platformStats;

  final AdminStatus usersStatus;
  final List<AdminUserEntity> users;
  final PaginationMeta? usersMeta;
  final AdminStatus userActionStatus;

  final AdminStatus featureFlagsStatus;
  final List<AdminFeatureFlagEntity> featureFlags;

  final AdminStatus moderationStatus;
  final List<AdminModerationEntity> moderationQueue;
  final PaginationMeta? moderationMeta;
  final AdminStatus moderationActionStatus;

  final AdminStatus reportsStatus;
  final List<AdminModerationEntity> reports;
  final PaginationMeta? reportsMeta;

  final AdminStatus listingsStatus;
  final List<AdminListingEntity> listings;
  final PaginationMeta? listingsMeta;
  final AdminStatus listingActionStatus;

  final AdminStatus auditLogsStatus;
  final List<AdminAuditLogEntity> auditLogs;
  final PaginationMeta? auditLogsMeta;

  final AdminStatus disputesStatus;
  final List<AdminDisputeEntity> disputes;
  final PaginationMeta? disputesMeta;
  final AdminDisputeEntity? selectedDispute;
  final AdminStatus disputeActionStatus;

  final String? errorMessage;

  const AdminState({
    this.dashboardStatus = AdminStatus.initial,
    this.dashboardStats,
    this.platformStatsStatus = AdminStatus.initial,
    this.platformStats,
    this.usersStatus = AdminStatus.initial,
    this.users = const [],
    this.usersMeta,
    this.userActionStatus = AdminStatus.initial,
    this.featureFlagsStatus = AdminStatus.initial,
    this.featureFlags = const [],
    this.moderationStatus = AdminStatus.initial,
    this.moderationQueue = const [],
    this.moderationMeta,
    this.moderationActionStatus = AdminStatus.initial,
    this.reportsStatus = AdminStatus.initial,
    this.reports = const [],
    this.reportsMeta,
    this.listingsStatus = AdminStatus.initial,
    this.listings = const [],
    this.listingsMeta,
    this.listingActionStatus = AdminStatus.initial,
    this.auditLogsStatus = AdminStatus.initial,
    this.auditLogs = const [],
    this.auditLogsMeta,
    this.disputesStatus = AdminStatus.initial,
    this.disputes = const [],
    this.disputesMeta,
    this.selectedDispute,
    this.disputeActionStatus = AdminStatus.initial,
    this.errorMessage,
  });

  AdminState copyWith({
    AdminStatus? dashboardStatus,
    AdminDashboardStatsEntity? dashboardStats,
    AdminStatus? platformStatsStatus,
    AdminPlatformStatsEntity? platformStats,
    AdminStatus? usersStatus,
    List<AdminUserEntity>? users,
    PaginationMeta? usersMeta,
    AdminStatus? userActionStatus,
    AdminStatus? featureFlagsStatus,
    List<AdminFeatureFlagEntity>? featureFlags,
    AdminStatus? moderationStatus,
    List<AdminModerationEntity>? moderationQueue,
    PaginationMeta? moderationMeta,
    AdminStatus? moderationActionStatus,
    AdminStatus? reportsStatus,
    List<AdminModerationEntity>? reports,
    PaginationMeta? reportsMeta,
    AdminStatus? listingsStatus,
    List<AdminListingEntity>? listings,
    PaginationMeta? listingsMeta,
    AdminStatus? listingActionStatus,
    AdminStatus? auditLogsStatus,
    List<AdminAuditLogEntity>? auditLogs,
    PaginationMeta? auditLogsMeta,
    AdminStatus? disputesStatus,
    List<AdminDisputeEntity>? disputes,
    PaginationMeta? disputesMeta,
    AdminDisputeEntity? selectedDispute,
    AdminStatus? disputeActionStatus,
    String? errorMessage,
  }) {
    return AdminState(
      dashboardStatus: dashboardStatus ?? this.dashboardStatus,
      dashboardStats: dashboardStats ?? this.dashboardStats,
      platformStatsStatus: platformStatsStatus ?? this.platformStatsStatus,
      platformStats: platformStats ?? this.platformStats,
      usersStatus: usersStatus ?? this.usersStatus,
      users: users ?? this.users,
      usersMeta: usersMeta ?? this.usersMeta,
      userActionStatus: userActionStatus ?? this.userActionStatus,
      featureFlagsStatus: featureFlagsStatus ?? this.featureFlagsStatus,
      featureFlags: featureFlags ?? this.featureFlags,
      moderationStatus: moderationStatus ?? this.moderationStatus,
      moderationQueue: moderationQueue ?? this.moderationQueue,
      moderationMeta: moderationMeta ?? this.moderationMeta,
      moderationActionStatus: moderationActionStatus ?? this.moderationActionStatus,
      reportsStatus: reportsStatus ?? this.reportsStatus,
      reports: reports ?? this.reports,
      reportsMeta: reportsMeta ?? this.reportsMeta,
      listingsStatus: listingsStatus ?? this.listingsStatus,
      listings: listings ?? this.listings,
      listingsMeta: listingsMeta ?? this.listingsMeta,
      listingActionStatus: listingActionStatus ?? this.listingActionStatus,
      auditLogsStatus: auditLogsStatus ?? this.auditLogsStatus,
      auditLogs: auditLogs ?? this.auditLogs,
      auditLogsMeta: auditLogsMeta ?? this.auditLogsMeta,
      disputesStatus: disputesStatus ?? this.disputesStatus,
      disputes: disputes ?? this.disputes,
      disputesMeta: disputesMeta ?? this.disputesMeta,
      selectedDispute: selectedDispute ?? this.selectedDispute,
      disputeActionStatus: disputeActionStatus ?? this.disputeActionStatus,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        dashboardStatus, dashboardStats,
        platformStatsStatus, platformStats,
        usersStatus, users, usersMeta, userActionStatus,
        featureFlagsStatus, featureFlags,
        moderationStatus, moderationQueue, moderationMeta, moderationActionStatus,
        reportsStatus, reports, reportsMeta,
        listingsStatus, listings, listingsMeta, listingActionStatus,
        auditLogsStatus, auditLogs, auditLogsMeta,
        disputesStatus, disputes, disputesMeta, selectedDispute, disputeActionStatus,
        errorMessage,
      ];
}
