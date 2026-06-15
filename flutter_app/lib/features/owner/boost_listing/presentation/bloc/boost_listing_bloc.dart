import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../domain/entities/boost_listing_entity.dart';
import '../../domain/usecases/boost_listing.dart';

part 'boost_listing_event.dart';
part 'boost_listing_state.dart';

class BoostListingBloc extends Bloc<BoostListingEvent, BoostListingState> {
  final BoostListing boostListing;

  BoostListingBloc({required String listingId, required this.boostListing})
      : super(
            const BoostListingState.initial().copyWith(listingId: listingId)) {
    on<BoostListingPlanSelected>(_onPlanSelected);
    on<BoostListingSubmitted>(_onSubmitted);
    on<BoostListingMessageCleared>(_onMessageCleared);
  }

  void _onPlanSelected(
    BoostListingPlanSelected event,
    Emitter<BoostListingState> emit,
  ) {
    emit(state.copyWith(selectedPlan: event.plan));
  }

  Future<void> _onSubmitted(
    BoostListingSubmitted event,
    Emitter<BoostListingState> emit,
  ) async {
    if (state.selectedPlan == null || state.listingId.isEmpty) return;

    emit(state.copyWith(status: BoostListingStatus.loading, message: null));

    final result = await boostListing(
      BoostListingParams(
        listingId: state.listingId,
        plan: state.selectedPlan!,
      ),
    );

    result.fold(
      (_) => emit(state.copyWith(
        status: BoostListingStatus.failure,
        message: 'Could not activate boost. Please try again.',
      )),
      (boostResult) => emit(state.copyWith(
        status: BoostListingStatus.success,
        result: boostResult,
        message: '${boostResult.plan.label} activated successfully!',
      )),
    );
  }

  void _onMessageCleared(
    BoostListingMessageCleared event,
    Emitter<BoostListingState> emit,
  ) {
    emit(state.copyWith(message: null));
  }
}
