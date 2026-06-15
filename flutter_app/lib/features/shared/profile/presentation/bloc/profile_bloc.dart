import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/usecases/usecase.dart';
import '../../domain/entities/site_visit_record.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/usecases/cancel_site_visit.dart';
import '../../domain/usecases/delete_account.dart';
import '../../domain/usecases/get_profile.dart';
import '../../domain/usecases/get_site_visits.dart';
import '../../domain/usecases/update_profile.dart';
import '../../domain/usecases/update_site_visit_status.dart';
import 'profile_event.dart';
import 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final GetProfile getProfile;
  final UpdateProfile updateProfile;
  final GetSiteVisits getSiteVisits;
  final CancelSiteVisit cancelSiteVisit;
  final UpdateSiteVisitStatus updateSiteVisitStatus;
  final DeleteAccount deleteAccount;

  ProfileBloc({
    required this.getProfile,
    required this.updateProfile,
    required this.getSiteVisits,
    required this.cancelSiteVisit,
    required this.updateSiteVisitStatus,
    required this.deleteAccount,
  }) : super(const ProfileState.initial()) {
    on<ProfileLoadRequested>(_onLoadRequested);
    on<ProfileRefreshRequested>(_onRefreshRequested);
    on<ProfileUpdateRequested>(_onUpdateRequested);
    on<VisitHistoryRefreshRequested>(_onVisitHistoryRefreshRequested);
    on<ProfileMessageCleared>(_onMessageCleared);
    on<CancelSiteVisitRequested>(_onCancelSiteVisitRequested);
    on<UpdateSiteVisitStatusRequested>(_onUpdateSiteVisitStatusRequested);
    on<DeleteAccountRequested>(_onDeleteAccountRequested);
    on<ProfileUpdatedSocket>(_onProfileUpdatedSocket);
    on<ProfileSiteVisitUpdatedSocket>(_onSiteVisitUpdatedSocket);
  }

  Future<void> _onLoadRequested(
    ProfileLoadRequested event,
    Emitter<ProfileState> emit,
  ) async {
    if (state.status == ProfileStatus.loaded) return;
    emit(state.copyWith(status: ProfileStatus.loading, clearMessage: true));
    await _loadAll(emit);
  }

  Future<void> _onRefreshRequested(
    ProfileRefreshRequested event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(
      status: state.profile == null ? ProfileStatus.loading : state.status,
      isLoadingVisits: true,
      clearMessage: true,
    ));
    await _loadAll(emit, successMessage: 'Profile refreshed');
  }

  Future<void> _onUpdateRequested(
    ProfileUpdateRequested event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(isSavingProfile: true, clearMessage: true));
    final result = await updateProfile(event.request);
    result.fold(
      (failure) => emit(_failureState(_messageForFailure(failure))),
      (profile) => emit(state.copyWith(
        status: ProfileStatus.loaded,
        profile: profile,
        isSavingProfile: false,
        message: 'Profile updated successfully',
      )),
    );
  }

  Future<void> _onVisitHistoryRefreshRequested(
    VisitHistoryRefreshRequested event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(isLoadingVisits: true, clearMessage: true));
    final result = await getSiteVisits(const NoParams());
    result.fold(
      (failure) => emit(_failureState(_messageForFailure(failure))),
      (visits) => emit(state.copyWith(
        status: ProfileStatus.loaded,
        visits: visits,
        isLoadingVisits: false,
        message: 'Visit history refreshed',
      )),
    );
  }

  void _onMessageCleared(
    ProfileMessageCleared event,
    Emitter<ProfileState> emit,
  ) {
    emit(state.copyWith(clearMessage: true));
  }

  Future<void> _loadAll(
    Emitter<ProfileState> emit, {
    String? successMessage,
  }) async {
    final profileResult = await getProfile(const NoParams());
    final visitResult = await getSiteVisits(const NoParams());

    profileResult.fold(
      (failure) => emit(_failureState(_messageForFailure(failure))),
      (profile) {
        visitResult.fold(
          (failure) => emit(state.copyWith(
            status: ProfileStatus.loaded,
            profile: profile,
            visits: const [],
            isSavingProfile: false,
            isLoadingVisits: false,
            message: _messageForFailure(failure),
          )),
          (visits) => emit(state.copyWith(
            status: ProfileStatus.loaded,
            profile: profile,
            visits: visits,
            isSavingProfile: false,
            isLoadingVisits: false,
            message: successMessage,
          )),
        );
      },
    );
  }

  ProfileState _failureState(String message) {
    return state.copyWith(
      status: ProfileStatus.failure,
      isSavingProfile: false,
      isLoadingVisits: false,
      message: message,
    );
  }

  String _messageForFailure(Failure failure) {
    if (failure is NetworkFailure) {
      return 'Network error. Please try again.';
    }
    return 'Something went wrong. Please try again.';
  }

  Future<void> _onCancelSiteVisitRequested(
    CancelSiteVisitRequested event,
    Emitter<ProfileState> emit,
  ) async {
    final result = await cancelSiteVisit(event.visitId);
    result.fold(
      (failure) => emit(_failureState(_messageForFailure(failure))),
      (_) {
        final updated =
            state.visits.where((v) => v.id != event.visitId).toList();
        emit(state.copyWith(
          visits: updated,
          message: 'Visit cancelled successfully',
        ));
      },
    );
  }

  Future<void> _onUpdateSiteVisitStatusRequested(
    UpdateSiteVisitStatusRequested event,
    Emitter<ProfileState> emit,
  ) async {
    final result = await updateSiteVisitStatus(event.visitId, event.status);
    result.fold(
      (failure) => emit(_failureState(_messageForFailure(failure))),
      (updated) {
        final updatedVisits =
            state.visits.map((v) => v.id == updated.id ? updated : v).toList();
        emit(state.copyWith(
          visits: updatedVisits,
          message: 'Visit updated successfully',
        ));
      },
    );
  }

  Future<void> _onDeleteAccountRequested(
    DeleteAccountRequested event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(isDeletingAccount: true, clearMessage: true));
    final result = await deleteAccount();
    result.fold(
      (failure) => emit(state.copyWith(
        isDeletingAccount: false,
        message: _messageForFailure(failure),
      )),
      (_) => emit(state.copyWith(
        isDeletingAccount: false,
        status: ProfileStatus.initial,
        message: 'Account deleted',
      )),
    );
  }

  // ── WebSocket handlers ──────────────────────────────────────────────────────

  void _onProfileUpdatedSocket(
    ProfileUpdatedSocket event,
    Emitter<ProfileState> emit,
  ) {
    final d = event.data;
    final current = state.profile;

    final updated = UserProfile(
      fullName: d['fullName'] as String? ?? current?.fullName ?? '',
      email: d['email'] as String? ?? current?.email ?? '',
      phone: d['phone'] as String? ?? current?.phone ?? '',
      address: d['address'] as String? ?? current?.address ?? '',
      avatarUrl: d['avatarUrl'] as String? ?? current?.avatarUrl ?? '',
    );

    emit(state.copyWith(
      status: ProfileStatus.loaded,
      profile: updated,
      message: 'Profile updated',
    ));
  }

  void _onSiteVisitUpdatedSocket(
    ProfileSiteVisitUpdatedSocket event,
    Emitter<ProfileState> emit,
  ) {
    final d = event.data;
    final id = d['id'] as String?;
    if (id == null) return;

    final existingIndex = state.visits.indexWhere((v) => v.id == id);

    final updatedRecord = SiteVisitRecord(
      id: id,
      propertyName: d['propertyName'] as String? ?? '',
      propertyAddress: d['propertyAddress'] as String? ?? '',
      visitDate: d['visitDate'] as String? ?? '',
      visitTime: d['visitTime'] as String? ?? '',
      status: d['status'] as String? ?? 'pending',
      receiptUrl: d['receiptUrl'] as String?,
      notes: d['notes'] as String? ?? '',
    );

    List<SiteVisitRecord> updatedVisits;
    if (existingIndex >= 0) {
      // Patch existing record.
      updatedVisits = List.from(state.visits);
      final existing = state.visits[existingIndex];
      updatedVisits[existingIndex] = SiteVisitRecord(
        id: existing.id,
        propertyName: d['propertyName'] as String? ?? existing.propertyName,
        propertyAddress:
            d['propertyAddress'] as String? ?? existing.propertyAddress,
        visitDate: d['visitDate'] as String? ?? existing.visitDate,
        visitTime: d['visitTime'] as String? ?? existing.visitTime,
        status: d['status'] as String? ?? existing.status,
        receiptUrl: d['receiptUrl'] as String? ?? existing.receiptUrl,
        notes: d['notes'] as String? ?? existing.notes,
      );
    } else {
      // New visit — prepend.
      updatedVisits = [updatedRecord, ...state.visits];
    }

    emit(state.copyWith(
      status: ProfileStatus.loaded,
      visits: updatedVisits,
    ));
  }
}
