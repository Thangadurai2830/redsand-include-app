import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/error/failures.dart';
import '../../domain/entities/site_visit_request.dart';
import '../../domain/usecases/schedule_visit.dart';
import 'schedule_visit_event.dart';
import 'schedule_visit_state.dart';

class ScheduleVisitBloc extends Bloc<ScheduleVisitEvent, ScheduleVisitState> {
  final ScheduleVisit scheduleVisit;

  ScheduleVisitBloc({required this.scheduleVisit})
      : super(const ScheduleVisitInitial()) {
    on<ScheduleVisitSubmitted>(_onSubmitted);
    on<ScheduleVisitUpdatedSocket>(_onUpdatedSocket);
  }

  Future<void> _onSubmitted(
    ScheduleVisitSubmitted event,
    Emitter<ScheduleVisitState> emit,
  ) async {
    emit(const ScheduleVisitLoading());

    final result = await scheduleVisit(
      SiteVisitRequest(
        listingId: event.listing.id,
        visitDate: event.visitDate,
        visitTime: event.visitTime,
        message: event.message,
      ),
    );

    result.fold(
      (failure) => emit(ScheduleVisitFailure(_messageForFailure(failure))),
      (message) => emit(ScheduleVisitSuccess(message)),
    );
  }

  void _onUpdatedSocket(
    ScheduleVisitUpdatedSocket event,
    Emitter<ScheduleVisitState> emit,
  ) {
    final d = event.data;
    final visitStatus = d['status'] as String? ?? 'updated';
    final message = switch (visitStatus) {
      'confirmed' => 'Your site visit has been confirmed!',
      'rescheduled' => 'Your site visit has been rescheduled.',
      'cancelled' => 'Your site visit was cancelled.',
      _ => 'Your site visit status was updated.',
    };
    emit(ScheduleVisitOwnerUpdated(
      visitStatus: visitStatus,
      message: message,
      raw: d,
    ));
  }

  String _messageForFailure(Failure failure) {
    if (failure is NetworkFailure) {
      return 'Unable to schedule your visit right now. Please try again.';
    }
    return 'Something went wrong. Please try again.';
  }
}
