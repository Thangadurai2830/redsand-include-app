import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/user/property_details/domain/entities/property_review_entity.dart';
import 'package:flutter_app/features/user/reviews/domain/entities/review_submission_request.dart';
import 'package:flutter_app/features/user/reviews/domain/repositories/reviews_repository.dart';
import 'package:flutter_app/features/user/reviews/domain/usecases/delete_review.dart';
import 'package:flutter_app/features/user/reviews/domain/usecases/get_property_reviews.dart';
import 'package:flutter_app/features/user/reviews/domain/usecases/submit_review.dart';
import 'package:flutter_app/features/user/reviews/domain/usecases/update_review.dart';
import 'package:flutter_app/features/user/reviews/presentation/bloc/reviews_bloc.dart';
import 'package:flutter_app/features/user/reviews/presentation/bloc/reviews_event.dart';
import 'package:flutter_app/features/user/reviews/presentation/bloc/reviews_state.dart';

class _FakeGetReviews implements GetPropertyReviews {
  final Either<Failure, List<PropertyReviewEntity>> result;
  _FakeGetReviews(this.result);

  @override
  Future<Either<Failure, List<PropertyReviewEntity>>> call(
          String listingId) async =>
      result;

  @override
  ReviewsRepository get repository => throw UnimplementedError();
}

class _FakeSubmitReview implements SubmitReview {
  final Either<Failure, String> result;
  _FakeSubmitReview(this.result);

  @override
  Future<Either<Failure, String>> call(ReviewSubmissionRequest params) async =>
      result;

  @override
  ReviewsRepository get repository => throw UnimplementedError();
}

class _FakeUpdateReview implements UpdateReview {
  _FakeUpdateReview();

  @override
  Future<Either<Failure, String>> call(String reviewId,
          {int? rating, String? body}) async =>
      const Right('Updated');

  @override
  ReviewsRepository get repository => throw UnimplementedError();
}

class _FakeDeleteReview implements DeleteReview {
  _FakeDeleteReview();

  @override
  Future<Either<Failure, String>> call(String reviewId) async =>
      const Right('Deleted');

  @override
  ReviewsRepository get repository => throw UnimplementedError();
}

const _review = PropertyReviewEntity(
  reviewerName: 'Alice',
  rating: 4.5,
  dateLabel: 'May 2024',
  comment: 'Great place!',
);

ReviewsBloc _buildBloc({
  Either<Failure, List<PropertyReviewEntity>>? getResult,
  Either<Failure, String>? submitResult,
}) {
  return ReviewsBloc(
    getPropertyReviews: _FakeGetReviews(getResult ?? const Right([_review])),
    submitReview:
        _FakeSubmitReview(submitResult ?? const Right('Review submitted!')),
    updateReview: _FakeUpdateReview(),
    deleteReview: _FakeDeleteReview(),
  );
}

void main() {
  group('ReviewsBloc', () {
    test('initial state is ReviewsState.initial', () {
      final bloc = _buildBloc();
      expect(bloc.state.status, ReviewsStatus.initial);
      expect(bloc.state.reviews, isEmpty);
      expect(bloc.state.isSubmitting, isFalse);
      expect(bloc.state.hasReviews, isFalse);
      bloc.close();
    });

    group('ReviewsRequested', () {
      blocTest<ReviewsBloc, ReviewsState>(
        'emits [loading, loaded] with reviews on success',
        build: _buildBloc,
        act: (b) => b.add(const ReviewsRequested('listing-1')),
        expect: () => [
          predicate<ReviewsState>((s) => s.status == ReviewsStatus.loading),
          predicate<ReviewsState>((s) =>
              s.status == ReviewsStatus.loaded &&
              s.reviews.isNotEmpty &&
              s.hasReviews),
        ],
      );

      blocTest<ReviewsBloc, ReviewsState>(
        'emits [loading, failure] with message on error',
        build: () => _buildBloc(getResult: const Left(NetworkFailure())),
        act: (b) => b.add(const ReviewsRequested('listing-1')),
        expect: () => [
          predicate<ReviewsState>((s) => s.status == ReviewsStatus.loading),
          predicate<ReviewsState>(
              (s) => s.status == ReviewsStatus.failure && s.message != null),
        ],
      );
    });

    group('ReviewSubmitted', () {
      const request = ReviewSubmissionRequest(
        listingId: 'listing-1',
        rating: 5,
        reviewBody: 'Excellent!',
      );

      blocTest<ReviewsBloc, ReviewsState>(
        'emits loaded with success message after submit and refresh',
        build: _buildBloc,
        act: (b) => b.add(const ReviewSubmitted(request)),
        expect: () => [
          predicate<ReviewsState>((s) => s.isSubmitting == true),
          predicate<ReviewsState>((s) =>
              s.isSubmitting == false &&
              s.status == ReviewsStatus.loaded &&
              s.message != null),
        ],
      );

      blocTest<ReviewsBloc, ReviewsState>(
        'emits failure message when submit fails',
        build: () => _buildBloc(submitResult: const Left(NetworkFailure())),
        act: (b) => b.add(const ReviewSubmitted(request)),
        expect: () => [
          predicate<ReviewsState>((s) => s.isSubmitting == true),
          predicate<ReviewsState>((s) =>
              s.isSubmitting == false &&
              s.status == ReviewsStatus.failure &&
              s.message != null),
        ],
      );
    });

    group('ReviewsMessageCleared', () {
      blocTest<ReviewsBloc, ReviewsState>(
        'clears message',
        build: _buildBloc,
        seed: () => const ReviewsState(
          status: ReviewsStatus.loaded,
          reviews: [],
          isSubmitting: false,
          message: 'some message',
        ),
        act: (b) => b.add(const ReviewsMessageCleared()),
        expect: () => [
          predicate<ReviewsState>((s) => s.message == null),
        ],
      );
    });
  });
}
