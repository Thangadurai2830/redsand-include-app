import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/error/failures.dart';
import '../../../property_details/domain/entities/property_review_entity.dart';
import '../../domain/usecases/delete_review.dart';
import '../../domain/usecases/get_property_reviews.dart';
import '../../domain/usecases/submit_review.dart';
import '../../domain/usecases/update_review.dart';
import 'reviews_event.dart';
import 'reviews_state.dart';

class ReviewsBloc extends Bloc<ReviewsEvent, ReviewsState> {
  final GetPropertyReviews getPropertyReviews;
  final SubmitReview submitReview;
  final UpdateReview updateReview;
  final DeleteReview deleteReview;

  ReviewsBloc({
    required this.getPropertyReviews,
    required this.submitReview,
    required this.updateReview,
    required this.deleteReview,
  }) : super(const ReviewsState.initial()) {
    on<ReviewsRequested>(_onRequested);
    on<ReviewSubmitted>(_onSubmitted);
    on<ReviewUpdateRequested>(_onUpdateRequested);
    on<ReviewDeleteRequested>(_onDeleteRequested);
    on<ReviewsMessageCleared>(_onMessageCleared);
    on<ReviewNewSocket>(_onReviewNewSocket);
  }

  Future<void> _onRequested(
    ReviewsRequested event,
    Emitter<ReviewsState> emit,
  ) async {
    emit(state.copyWith(status: ReviewsStatus.loading, clearMessage: true));
    final result = await getPropertyReviews(event.listingId);
    result.fold(
      (failure) => emit(state.copyWith(
        status: ReviewsStatus.failure,
        message: _messageForFailure(failure),
      )),
      (reviews) => emit(state.copyWith(
        status: ReviewsStatus.loaded,
        reviews: reviews,
      )),
    );
  }

  Future<void> _onSubmitted(
    ReviewSubmitted event,
    Emitter<ReviewsState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearMessage: true));
    final result = await submitReview(event.request);
    await result.fold(
      (failure) async => emit(state.copyWith(
        isSubmitting: false,
        status: ReviewsStatus.failure,
        message: _messageForFailure(failure),
      )),
      (message) async {
        final refreshed = await getPropertyReviews(event.request.listingId);
        refreshed.fold(
          (failure) => emit(state.copyWith(
            isSubmitting: false,
            status: ReviewsStatus.loaded,
            message: message,
          )),
          (reviews) => emit(state.copyWith(
            isSubmitting: false,
            status: ReviewsStatus.loaded,
            reviews: reviews,
            message: message,
          )),
        );
      },
    );
  }

  Future<void> _onUpdateRequested(
    ReviewUpdateRequested event,
    Emitter<ReviewsState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearMessage: true));
    final result = await updateReview(event.reviewId,
        rating: event.rating, body: event.body);
    await result.fold(
      (failure) async => emit(state.copyWith(
        isSubmitting: false,
        status: ReviewsStatus.failure,
        message: _messageForFailure(failure),
      )),
      (message) async {
        final refreshed = await getPropertyReviews(event.listingId);
        refreshed.fold(
          (failure) => emit(state.copyWith(
            isSubmitting: false,
            status: ReviewsStatus.loaded,
            message: message,
          )),
          (reviews) => emit(state.copyWith(
            isSubmitting: false,
            status: ReviewsStatus.loaded,
            reviews: reviews,
            message: message,
          )),
        );
      },
    );
  }

  Future<void> _onDeleteRequested(
    ReviewDeleteRequested event,
    Emitter<ReviewsState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearMessage: true));
    final result = await deleteReview(event.reviewId);
    await result.fold(
      (failure) async => emit(state.copyWith(
        isSubmitting: false,
        status: ReviewsStatus.failure,
        message: _messageForFailure(failure),
      )),
      (message) async {
        final refreshed = await getPropertyReviews(event.listingId);
        refreshed.fold(
          (failure) => emit(state.copyWith(
            isSubmitting: false,
            status: ReviewsStatus.loaded,
            message: message,
          )),
          (reviews) => emit(state.copyWith(
            isSubmitting: false,
            status: ReviewsStatus.loaded,
            reviews: reviews,
            message: message,
          )),
        );
      },
    );
  }

  void _onMessageCleared(
    ReviewsMessageCleared event,
    Emitter<ReviewsState> emit,
  ) {
    emit(state.copyWith(clearMessage: true));
  }

  void _onReviewNewSocket(
    ReviewNewSocket event,
    Emitter<ReviewsState> emit,
  ) {
    final d = event.data;
    try {
      final review = PropertyReviewEntity(
        reviewerName: d['reviewerName'] as String? ?? 'Anonymous',
        rating: (d['rating'] as num?)?.toDouble() ?? 0.0,
        dateLabel: d['dateLabel'] as String? ?? 'Just now',
        comment: d['comment'] as String? ?? '',
      );
      final isDuplicate = state.reviews.any(
        (r) =>
            r.reviewerName == review.reviewerName &&
            r.comment == review.comment,
      );
      if (isDuplicate) return;
      emit(state.copyWith(
        status: ReviewsStatus.loaded,
        reviews: [review, ...state.reviews],
      ));
    } catch (_) {}
  }

  String _messageForFailure(Failure failure) {
    if (failure is NetworkFailure) {
      return 'Unable to reach reviews service. Please try again.';
    }
    return 'Something went wrong. Please try again.';
  }
}
