import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/admin_audit_log_entity.dart';
import '../../domain/entities/admin_dispute_entity.dart';
import '../../domain/entities/admin_feature_flag_entity.dart';
import '../../domain/entities/admin_listing_entity.dart';
import '../../domain/entities/admin_moderation_entity.dart';
import '../../domain/entities/admin_stats_entity.dart';
import '../../domain/entities/admin_user_entity.dart';
import '../../domain/entities/pagination_meta.dart';
import '../../domain/usecases/approve_listing.dart' as uc;
import '../../domain/usecases/get_admin_listings.dart';
import '../../domain/usecases/get_admin_users.dart';
import '../../domain/usecases/get_audit_logs.dart';
import '../../domain/usecases/get_dashboard_stats.dart';
import '../../domain/usecases/get_dispute_by_id.dart';
import '../../domain/usecases/get_disputes.dart';
import '../../domain/usecases/get_feature_flags.dart';
import '../../domain/usecases/get_moderation_queue.dart';
import '../../domain/usecases/get_platform_stats.dart';
import '../../domain/usecases/get_reports.dart';
import '../../domain/usecases/moderation_action.dart' as uc;
import '../../domain/usecases/reject_listing.dart' as uc;
import '../../domain/usecases/resolve_dispute.dart' as uc;
import '../../domain/usecases/resolve_report.dart' as uc;
import '../../domain/usecases/set_user_status.dart' as uc;
import '../../domain/usecases/update_feature_flag.dart';
import '../../domain/usecases/update_user.dart' as uc;

part 'admin_event.dart';
part 'admin_state.dart';

class AdminBloc extends Bloc<AdminEvent, AdminState> {
  final GetDashboardStats getDashboardStats;
  final GetPlatformStats getPlatformStats;
  final GetAdminUsers getAdminUsers;
  final uc.SetUserStatus setUserStatusUC;
  final uc.UpdateUser updateUserUC;
  final GetFeatureFlags getFeatureFlags;
  final UpdateFeatureFlag updateFeatureFlag;
  final GetModerationQueue getModerationQueue;
  final GetReports getReports;
  final uc.ResolveReport resolveReportUC;
  final GetAdminListings getAdminListings;
  final uc.ApproveListing approveListingUC;
  final uc.RejectListing rejectListingUC;
  final GetAuditLogs getAuditLogs;
  final GetDisputes getDisputes;
  final GetDisputeById getDisputeById;
  final uc.ResolveDispute resolveDisputeUC;
  final uc.ModerationAction moderationActionUC;

  AdminBloc({
    required this.getDashboardStats,
    required this.getPlatformStats,
    required this.getAdminUsers,
    required this.setUserStatusUC,
    required this.updateUserUC,
    required this.getFeatureFlags,
    required this.updateFeatureFlag,
    required this.getModerationQueue,
    required this.getReports,
    required this.resolveReportUC,
    required this.getAdminListings,
    required this.approveListingUC,
    required this.rejectListingUC,
    required this.getAuditLogs,
    required this.getDisputes,
    required this.getDisputeById,
    required this.resolveDisputeUC,
    required this.moderationActionUC,
  }) : super(const AdminState()) {
    on<LoadDashboardStats>(_onLoadDashboardStats);
    on<LoadPlatformStats>(_onLoadPlatformStats);
    on<LoadUsers>(_onLoadUsers);
    on<SetUserStatus>(_onSetUserStatus);
    on<UpdateUser>(_onUpdateUser);
    on<LoadFeatureFlags>(_onLoadFeatureFlags);
    on<ToggleFeatureFlag>(_onToggleFeatureFlag);
    on<LoadModerationQueue>(_onLoadModerationQueue);
    on<LoadReports>(_onLoadReports);
    on<ResolveReport>(_onResolveReport);
    on<LoadListings>(_onLoadListings);
    on<ApproveListing>(_onApproveListing);
    on<RejectListing>(_onRejectListing);
    on<LoadAuditLogs>(_onLoadAuditLogs);
    on<LoadDisputes>(_onLoadDisputes);
    on<LoadDisputeById>(_onLoadDisputeById);
    on<ResolveDispute>(_onResolveDispute);
    on<RunModerationAction>(_onRunModerationAction);
  }

  Future<void> _onLoadDashboardStats(LoadDashboardStats event, Emitter<AdminState> emit) async {
    emit(state.copyWith(dashboardStatus: AdminStatus.loading));
    final result = await getDashboardStats(const NoParams());
    result.fold(
      (f) => emit(state.copyWith(dashboardStatus: AdminStatus.failure, errorMessage: f.toString())),
      (stats) => emit(state.copyWith(dashboardStatus: AdminStatus.success, dashboardStats: stats)),
    );
  }

  Future<void> _onLoadPlatformStats(LoadPlatformStats event, Emitter<AdminState> emit) async {
    emit(state.copyWith(platformStatsStatus: AdminStatus.loading));
    final result = await getPlatformStats(const NoParams());
    result.fold(
      (f) => emit(state.copyWith(platformStatsStatus: AdminStatus.failure, errorMessage: f.toString())),
      (stats) => emit(state.copyWith(platformStatsStatus: AdminStatus.success, platformStats: stats)),
    );
  }

  Future<void> _onLoadUsers(LoadUsers event, Emitter<AdminState> emit) async {
    emit(state.copyWith(usersStatus: AdminStatus.loading));
    final result = await getAdminUsers(GetAdminUsersParams(page: event.page, role: event.role));
    result.fold(
      (f) => emit(state.copyWith(usersStatus: AdminStatus.failure, errorMessage: f.toString())),
      (paged) => emit(state.copyWith(
        usersStatus: AdminStatus.success,
        users: paged.items,
        usersMeta: paged.meta,
      )),
    );
  }

  Future<void> _onSetUserStatus(SetUserStatus event, Emitter<AdminState> emit) async {
    emit(state.copyWith(userActionStatus: AdminStatus.loading));
    final result = await setUserStatusUC(uc.SetUserStatusParams(id: event.userId, isActive: event.isActive));
    result.fold(
      (f) => emit(state.copyWith(userActionStatus: AdminStatus.failure, errorMessage: f.toString())),
      (updated) {
        final newUsers = state.users.map((u) => u.id == updated.id ? updated : u).toList();
        emit(state.copyWith(userActionStatus: AdminStatus.success, users: newUsers));
      },
    );
  }

  Future<void> _onUpdateUser(UpdateUser event, Emitter<AdminState> emit) async {
    emit(state.copyWith(userActionStatus: AdminStatus.loading));
    final result = await updateUserUC(uc.UpdateUserParams(id: event.userId, data: event.data));
    result.fold(
      (f) => emit(state.copyWith(userActionStatus: AdminStatus.failure, errorMessage: f.toString())),
      (updated) {
        final newUsers = state.users.map((u) => u.id == updated.id ? updated : u).toList();
        emit(state.copyWith(userActionStatus: AdminStatus.success, users: newUsers));
      },
    );
  }

  Future<void> _onLoadFeatureFlags(LoadFeatureFlags event, Emitter<AdminState> emit) async {
    emit(state.copyWith(featureFlagsStatus: AdminStatus.loading));
    final result = await getFeatureFlags(const NoParams());
    result.fold(
      (f) => emit(state.copyWith(featureFlagsStatus: AdminStatus.failure, errorMessage: f.toString())),
      (flags) => emit(state.copyWith(featureFlagsStatus: AdminStatus.success, featureFlags: flags)),
    );
  }

  Future<void> _onToggleFeatureFlag(ToggleFeatureFlag event, Emitter<AdminState> emit) async {
    final result = await updateFeatureFlag(UpdateFeatureFlagParams(key: event.key, enabled: event.enabled));
    result.fold(
      (f) => emit(state.copyWith(featureFlagsStatus: AdminStatus.failure, errorMessage: f.toString())),
      (updated) {
        final newFlags = state.featureFlags.map((f) => f.key == updated.key ? updated : f).toList();
        emit(state.copyWith(featureFlags: newFlags));
      },
    );
  }

  Future<void> _onLoadModerationQueue(LoadModerationQueue event, Emitter<AdminState> emit) async {
    emit(state.copyWith(moderationStatus: AdminStatus.loading));
    final result = await getModerationQueue(GetModerationQueueParams(page: event.page));
    result.fold(
      (f) => emit(state.copyWith(moderationStatus: AdminStatus.failure, errorMessage: f.toString())),
      (paged) => emit(state.copyWith(
        moderationStatus: AdminStatus.success,
        moderationQueue: paged.items,
        moderationMeta: paged.meta,
      )),
    );
  }

  Future<void> _onLoadReports(LoadReports event, Emitter<AdminState> emit) async {
    emit(state.copyWith(reportsStatus: AdminStatus.loading));
    final result = await getReports(GetReportsParams(page: event.page, status: event.status));
    result.fold(
      (f) => emit(state.copyWith(reportsStatus: AdminStatus.failure, errorMessage: f.toString())),
      (paged) => emit(state.copyWith(
        reportsStatus: AdminStatus.success,
        reports: paged.items,
        reportsMeta: paged.meta,
      )),
    );
  }

  Future<void> _onResolveReport(ResolveReport event, Emitter<AdminState> emit) async {
    final result = await resolveReportUC(uc.ResolveReportParams(id: event.reportId, status: event.status, note: event.note));
    result.fold(
      (f) => emit(state.copyWith(reportsStatus: AdminStatus.failure, errorMessage: f.toString())),
      (updated) {
        final newReports = state.reports.map((r) => r.id == updated.id ? updated : r).toList();
        emit(state.copyWith(reports: newReports));
      },
    );
  }

  Future<void> _onLoadListings(LoadListings event, Emitter<AdminState> emit) async {
    emit(state.copyWith(listingsStatus: AdminStatus.loading));
    final result = await getAdminListings(GetAdminListingsParams(page: event.page, status: event.status, city: event.city));
    result.fold(
      (f) => emit(state.copyWith(listingsStatus: AdminStatus.failure, errorMessage: f.toString())),
      (paged) => emit(state.copyWith(
        listingsStatus: AdminStatus.success,
        listings: paged.items,
        listingsMeta: paged.meta,
      )),
    );
  }

  Future<void> _onApproveListing(ApproveListing event, Emitter<AdminState> emit) async {
    emit(state.copyWith(listingActionStatus: AdminStatus.loading));
    final result = await approveListingUC(uc.ApproveListingParams(event.listingId));
    result.fold(
      (f) => emit(state.copyWith(listingActionStatus: AdminStatus.failure, errorMessage: f.toString())),
      (updated) {
        final newListings = state.listings.map((l) => l.id == updated.id ? updated : l).toList();
        emit(state.copyWith(listingActionStatus: AdminStatus.success, listings: newListings));
      },
    );
  }

  Future<void> _onRejectListing(RejectListing event, Emitter<AdminState> emit) async {
    emit(state.copyWith(listingActionStatus: AdminStatus.loading));
    final result = await rejectListingUC(uc.RejectListingParams(id: event.listingId, reason: event.reason));
    result.fold(
      (f) => emit(state.copyWith(listingActionStatus: AdminStatus.failure, errorMessage: f.toString())),
      (updated) {
        final newListings = state.listings.map((l) => l.id == updated.id ? updated : l).toList();
        emit(state.copyWith(listingActionStatus: AdminStatus.success, listings: newListings));
      },
    );
  }

  Future<void> _onLoadAuditLogs(LoadAuditLogs event, Emitter<AdminState> emit) async {
    emit(state.copyWith(auditLogsStatus: AdminStatus.loading));
    final result = await getAuditLogs(GetAuditLogsParams(page: event.page));
    result.fold(
      (f) => emit(state.copyWith(auditLogsStatus: AdminStatus.failure, errorMessage: f.toString())),
      (paged) => emit(state.copyWith(
        auditLogsStatus: AdminStatus.success,
        auditLogs: paged.items,
        auditLogsMeta: paged.meta,
      )),
    );
  }

  Future<void> _onLoadDisputes(LoadDisputes event, Emitter<AdminState> emit) async {
    emit(state.copyWith(disputesStatus: AdminStatus.loading));
    final result = await getDisputes(GetDisputesParams(page: event.page, status: event.status));
    result.fold(
      (f) => emit(state.copyWith(disputesStatus: AdminStatus.failure, errorMessage: f.toString())),
      (paged) => emit(state.copyWith(
        disputesStatus: AdminStatus.success,
        disputes: paged.items,
        disputesMeta: paged.meta,
      )),
    );
  }

  Future<void> _onLoadDisputeById(LoadDisputeById event, Emitter<AdminState> emit) async {
    emit(state.copyWith(disputesStatus: AdminStatus.loading));
    final result = await getDisputeById(GetDisputeByIdParams(event.id));
    result.fold(
      (f) => emit(state.copyWith(disputesStatus: AdminStatus.failure, errorMessage: f.toString())),
      (dispute) => emit(state.copyWith(disputesStatus: AdminStatus.success, selectedDispute: dispute)),
    );
  }

  Future<void> _onResolveDispute(ResolveDispute event, Emitter<AdminState> emit) async {
    emit(state.copyWith(disputeActionStatus: AdminStatus.loading));
    final result = await resolveDisputeUC(
      uc.ResolveDisputeParams(id: event.id, status: event.status, resolution: event.resolution),
    );
    result.fold(
      (f) => emit(state.copyWith(disputeActionStatus: AdminStatus.failure, errorMessage: f.toString())),
      (updated) {
        final newDisputes = state.disputes.map((d) => d.id == updated.id ? updated : d).toList();
        emit(state.copyWith(
          disputeActionStatus: AdminStatus.success,
          disputes: newDisputes,
          selectedDispute: updated,
        ));
      },
    );
  }

  Future<void> _onRunModerationAction(RunModerationAction event, Emitter<AdminState> emit) async {
    emit(state.copyWith(moderationActionStatus: AdminStatus.loading));
    final result = await moderationActionUC(
      uc.ModerationActionParams(type: event.type, id: event.entityId, action: event.action, reason: event.reason),
    );
    result.fold(
      (f) => emit(state.copyWith(moderationActionStatus: AdminStatus.failure, errorMessage: f.toString())),
      (updated) {
        final newQueue = state.moderationQueue.map((m) => m.id == updated.id ? updated : m).toList();
        emit(state.copyWith(moderationActionStatus: AdminStatus.success, moderationQueue: newQueue));
      },
    );
  }
}
