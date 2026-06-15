import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/usecases/usecase.dart';
import '../../domain/entities/owner_analytics_entity.dart';
import '../../domain/entities/owner_buyer_interest_entity.dart';
import '../../domain/entities/owner_listing_entity.dart';
import '../../domain/entities/owner_listing_status.dart';
import '../../domain/entities/owner_profile.dart';
import '../../domain/usecases/delete_owner_profile.dart';
import '../../domain/usecases/get_owner_analytics.dart';
import '../../domain/usecases/get_owner_interests.dart';
import '../../domain/usecases/get_owner_listings.dart';
import '../../domain/usecases/get_owner_profile.dart';
import '../../domain/usecases/update_owner_profile.dart';

part 'owner_dashboard_event.dart';
part 'owner_dashboard_state.dart';

class OwnerDashboardBloc
    extends Bloc<OwnerDashboardEvent, OwnerDashboardState> {
  final GetOwnerProfile getOwnerProfile;
  final UpdateOwnerProfile updateOwnerProfile;
  final DeleteOwnerProfile deleteOwnerProfile;
  final GetOwnerListings getOwnerListings;
  final GetOwnerInterests getOwnerInterests;
  final GetOwnerAnalytics getOwnerAnalytics;

  OwnerDashboardBloc({
    required this.getOwnerProfile,
    required this.updateOwnerProfile,
    required this.deleteOwnerProfile,
    required this.getOwnerListings,
    required this.getOwnerInterests,
    required this.getOwnerAnalytics,
  }) : super(const OwnerDashboardState.initial()) {
    on<OwnerDashboardStarted>(_onStarted);
    on<OwnerDashboardRefreshed>(_onRefreshed);
    on<OwnerDashboardStatusFilterChanged>(_onFilterChanged);
    on<OwnerDashboardMessageCleared>(_onMessageCleared);
    on<OwnerProfileRequested>(_onProfileRequested);
    on<OwnerProfileUpdateRequested>(_onProfileUpdateRequested);
    on<OwnerProfileDeleteRequested>(_onProfileDeleteRequested);
  }

  Future<void> _onStarted(
    OwnerDashboardStarted event,
    Emitter<OwnerDashboardState> emit,
  ) async {
    if (state.status == OwnerDashboardStatus.loaded) return;
    await _loadAll(emit, markLoading: true);
  }

  Future<void> _onRefreshed(
    OwnerDashboardRefreshed event,
    Emitter<OwnerDashboardState> emit,
  ) async {
    await _loadAll(emit, markLoading: false);
  }

  void _onFilterChanged(
    OwnerDashboardStatusFilterChanged event,
    Emitter<OwnerDashboardState> emit,
  ) {
    emit(state.copyWith(selectedStatus: event.status));
  }

  void _onMessageCleared(
    OwnerDashboardMessageCleared event,
    Emitter<OwnerDashboardState> emit,
  ) {
    emit(state.copyWith(message: null));
  }

  Future<void> _loadAll(
    Emitter<OwnerDashboardState> emit, {
    required bool markLoading,
    bool keepMessage = false,
  }) async {
    if (markLoading) {
      emit(state.copyWith(status: OwnerDashboardStatus.loading, message: null));
    }

    final profileResult = await getOwnerProfile(const NoParams());
    final listingsResult = await getOwnerListings(const NoParams());
    final interestsResult = await getOwnerInterests(const NoParams());
    final analyticsResult = await getOwnerAnalytics(const NoParams());

    final failures = [
      profileResult.isLeft(),
      listingsResult.isLeft(),
      interestsResult.isLeft(),
      analyticsResult.isLeft(),
    ].where((failed) => failed).length;

    final updatedState = state.copyWith(
      status: failures == 0
          ? OwnerDashboardStatus.loaded
          : OwnerDashboardStatus.failure,
      profile: profileResult.fold((_) => null, (value) => value),
      listings: listingsResult.getOrElse(() => const []),
      interests: interestsResult.getOrElse(() => const []),
      analytics: analyticsResult.fold((_) => null, (value) => value),
      message: keepMessage
          ? state.message
          : failures > 0
              ? 'Some data could not be loaded.'
              : null,
    );
    emit(updatedState);
  }

  Future<void> _onProfileRequested(
    OwnerProfileRequested event,
    Emitter<OwnerDashboardState> emit,
  ) async {
    emit(state.copyWith(status: OwnerDashboardStatus.loading));
    final result = await getOwnerProfile(const NoParams());
    result.fold(
      (failure) => emit(state.copyWith(
        status: OwnerDashboardStatus.failure,
        message: 'Failed to load profile',
      )),
      (profile) => emit(state.copyWith(
        status: OwnerDashboardStatus.loaded,
        profile: profile,
        message: 'Profile loaded successfully',
      )),
    );
  }

  Future<void> _onProfileUpdateRequested(
    OwnerProfileUpdateRequested event,
    Emitter<OwnerDashboardState> emit,
  ) async {
    emit(state.copyWith(status: OwnerDashboardStatus.loading));
    final result =
        await updateOwnerProfile(UpdateOwnerProfileParams(event.fields));
    result.fold(
      (failure) => emit(state.copyWith(
        status: OwnerDashboardStatus.failure,
        message: 'Failed to update profile',
      )),
      (profile) => emit(state.copyWith(
        status: OwnerDashboardStatus.loaded,
        profile: profile,
        message: 'Profile updated successfully',
      )),
    );
  }

  Future<void> _onProfileDeleteRequested(
    OwnerProfileDeleteRequested event,
    Emitter<OwnerDashboardState> emit,
  ) async {
    emit(state.copyWith(status: OwnerDashboardStatus.loading));
    final result = await deleteOwnerProfile(const NoParams());
    result.fold(
      (failure) => emit(state.copyWith(
        status: OwnerDashboardStatus.failure,
        message: 'Failed to delete profile',
      )),
      (_) => emit(state.copyWith(
        status: OwnerDashboardStatus.loaded,
        profile: null,
        message: 'Profile deleted successfully',
      )),
    );
  }
}
