part of 'admin_bloc.dart';

abstract class AdminEvent extends Equatable {
  const AdminEvent();
  @override
  List<Object?> get props => [];
}

// Dashboard
class LoadDashboardStats extends AdminEvent {
  const LoadDashboardStats();
}

class LoadPlatformStats extends AdminEvent {
  const LoadPlatformStats();
}

// Users
class LoadUsers extends AdminEvent {
  final int page;
  final String? role;
  const LoadUsers({this.page = 1, this.role});

  @override
  List<Object?> get props => [page, role];
}

class SetUserStatus extends AdminEvent {
  final String userId;
  final bool isActive;
  const SetUserStatus({required this.userId, required this.isActive});

  @override
  List<Object?> get props => [userId, isActive];
}

class UpdateUser extends AdminEvent {
  final String userId;
  final Map<String, dynamic> data;
  const UpdateUser({required this.userId, required this.data});

  @override
  List<Object?> get props => [userId, data];
}

// Feature flags
class LoadFeatureFlags extends AdminEvent {
  const LoadFeatureFlags();
}

class ToggleFeatureFlag extends AdminEvent {
  final String key;
  final bool enabled;
  const ToggleFeatureFlag({required this.key, required this.enabled});

  @override
  List<Object?> get props => [key, enabled];
}

// Moderation
class LoadModerationQueue extends AdminEvent {
  final int page;
  const LoadModerationQueue({this.page = 1});

  @override
  List<Object?> get props => [page];
}

// Reports
class LoadReports extends AdminEvent {
  final int page;
  final String? status;
  const LoadReports({this.page = 1, this.status});

  @override
  List<Object?> get props => [page, status];
}

class ResolveReport extends AdminEvent {
  final String reportId;
  final String status;
  final String? note;
  const ResolveReport({required this.reportId, required this.status, this.note});

  @override
  List<Object?> get props => [reportId, status, note];
}

// Listings
class LoadListings extends AdminEvent {
  final int page;
  final String? status;
  final String? city;
  const LoadListings({this.page = 1, this.status, this.city});

  @override
  List<Object?> get props => [page, status, city];
}

class ApproveListing extends AdminEvent {
  final String listingId;
  const ApproveListing(this.listingId);

  @override
  List<Object?> get props => [listingId];
}

class RejectListing extends AdminEvent {
  final String listingId;
  final String? reason;
  const RejectListing({required this.listingId, this.reason});

  @override
  List<Object?> get props => [listingId, reason];
}

// Audit logs
class LoadAuditLogs extends AdminEvent {
  final int page;
  const LoadAuditLogs({this.page = 1});

  @override
  List<Object?> get props => [page];
}

// Disputes
class LoadDisputes extends AdminEvent {
  final int page;
  final String? status;
  const LoadDisputes({this.page = 1, this.status});

  @override
  List<Object?> get props => [page, status];
}

class LoadDisputeById extends AdminEvent {
  final String id;
  const LoadDisputeById(this.id);

  @override
  List<Object?> get props => [id];
}

class ResolveDispute extends AdminEvent {
  final String id;
  final String status;
  final String? resolution;
  const ResolveDispute({required this.id, required this.status, this.resolution});

  @override
  List<Object?> get props => [id, status, resolution];
}

// Moderation action
class RunModerationAction extends AdminEvent {
  final String type;
  final String entityId;
  final String action;
  final String? reason;
  const RunModerationAction({required this.type, required this.entityId, required this.action, this.reason});

  @override
  List<Object?> get props => [type, entityId, action, reason];
}
