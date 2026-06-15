import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../../core/usecases/usecase.dart';
import '../../../../owner/domain/entities/owner_buyer_interest_entity.dart';
import '../../domain/entities/owner_site_visit_entity.dart';
import '../../domain/usecases/get_owner_seeker_interests.dart';
import '../../domain/usecases/get_owner_site_visits.dart';
import '../../domain/usecases/respond_to_site_visit.dart';

part 'seeker_interactions_event.dart';
part 'seeker_interactions_state.dart';

class SeekerInteractionsBloc
    extends Bloc<SeekerInteractionsEvent, SeekerInteractionsState> {
  final GetOwnerSeekerInterests getOwnerSeekerInterests;
  final GetOwnerSiteVisits getOwnerSiteVisits;
  final RespondToSiteVisit respondToSiteVisit;

  SeekerInteractionsBloc({
    required this.getOwnerSeekerInterests,
    required this.getOwnerSiteVisits,
    required this.respondToSiteVisit,
  }) : super(const SeekerInteractionsState.initial()) {
    on<SeekerInteractionsStarted>(_onStarted);
    on<SeekerInteractionsRefreshed>(_onRefreshed);
    on<SeekerInteractionsTabChanged>(_onTabChanged);
    on<SeekerInteractionsVisitResponded>(_onVisitResponded);
    on<SeekerInteractionsMessageCleared>(_onMessageCleared);
  }

  Future<void> _onStarted(
    SeekerInteractionsStarted event,
    Emitter<SeekerInteractionsState> emit,
  ) async {
    if (state.status == SeekerInteractionsStatus.loaded) return;
    await _loadAll(emit, markLoading: true);
  }

  Future<void> _onRefreshed(
    SeekerInteractionsRefreshed event,
    Emitter<SeekerInteractionsState> emit,
  ) async {
    await _loadAll(emit, markLoading: false);
  }

  void _onTabChanged(
    SeekerInteractionsTabChanged event,
    Emitter<SeekerInteractionsState> emit,
  ) {
    emit(state.copyWith(activeTab: event.tab));
  }

  Future<void> _onVisitResponded(
    SeekerInteractionsVisitResponded event,
    Emitter<SeekerInteractionsState> emit,
  ) async {
    emit(state.copyWith(
      respondingVisitIds: {...state.respondingVisitIds, event.visitId},
      message: null,
    ));

    final result = await respondToSiteVisit(RespondToSiteVisitParams(
      visitId: event.visitId,
      response: event.response,
    ));

    result.fold(
      (_) {
        emit(state.copyWith(
          respondingVisitIds: {...state.respondingVisitIds}
            ..remove(event.visitId),
          status: SeekerInteractionsStatus.failure,
          message: 'Failed to respond to visit request.',
        ));
      },
      (updated) {
        final updatedVisits = state.siteVisits
            .map((v) => v.id == updated.id ? updated : v)
            .toList(growable: false);
        emit(state.copyWith(
          respondingVisitIds: {...state.respondingVisitIds}
            ..remove(event.visitId),
          siteVisits: updatedVisits,
          status: SeekerInteractionsStatus.loaded,
          message: event.response == SiteVisitStatus.accepted
              ? 'Site visit accepted.'
              : 'Site visit declined.',
        ));
      },
    );
  }

  void _onMessageCleared(
    SeekerInteractionsMessageCleared event,
    Emitter<SeekerInteractionsState> emit,
  ) {
    emit(state.copyWith(message: null));
  }

  Future<void> _loadAll(
    Emitter<SeekerInteractionsState> emit, {
    required bool markLoading,
  }) async {
    if (markLoading) {
      emit(state.copyWith(
          status: SeekerInteractionsStatus.loading, message: null));
    }

    final interestsResult = await getOwnerSeekerInterests(const NoParams());
    final visitsResult = await getOwnerSiteVisits(const NoParams());

    final bothFailed = interestsResult.isLeft() && visitsResult.isLeft();
    final partialFailure =
        !bothFailed && (interestsResult.isLeft() || visitsResult.isLeft());

    emit(state.copyWith(
      status: bothFailed
          ? SeekerInteractionsStatus.failure
          : SeekerInteractionsStatus.loaded,
      interests: interestsResult.getOrElse(() => const []),
      siteVisits: visitsResult.getOrElse(() => const []),
      message: partialFailure ? 'Some data could not be refreshed.' : null,
    ));
  }
}
