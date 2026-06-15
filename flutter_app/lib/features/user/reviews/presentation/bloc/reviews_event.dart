import 'package:equatable/equatable.dart';

import '../../domain/entities/review_submission_request.dart';

sealed class ReviewsEvent extends Equatable {
  const ReviewsEvent();

  @override
  List<Object?> get props => [];
}

class ReviewsRequested extends ReviewsEvent {
  final String listingId;

  const ReviewsRequested(this.listingId);

  @override
  List<Object?> get props => [listingId];
}

class ReviewSubmitted extends ReviewsEvent {
  final ReviewSubmissionRequest request;

  const ReviewSubmitted(this.request);

  @override
  List<Object?> get props => [request];
}

class ReviewsMessageCleared extends ReviewsEvent {
  const ReviewsMessageCleared();
}

class ReviewUpdateRequested extends ReviewsEvent {
  final String reviewId;
  final String listingId;
  final int? rating;
  final String? body;

  const ReviewUpdateRequested({
    required this.reviewId,
    required this.listingId,
    this.rating,
    this.body,
  });

  @override
  List<Object?> get props => [reviewId, listingId, rating, body];
}

class ReviewDeleteRequested extends ReviewsEvent {
  final String reviewId;
  final String listingId;

  const ReviewDeleteRequested({required this.reviewId, required this.listingId});

  @override
  List<Object?> get props => [reviewId, listingId];
}

// ── WebSocket events ──────────────────────────────────────────────────────────

/// A new review was posted for the currently viewed property.
class ReviewNewSocket extends ReviewsEvent {
  final Map<String, dynamic> data;
  const ReviewNewSocket(this.data);

  @override
  List<Object?> get props => [data];
}
