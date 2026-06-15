import 'package:dartz/dartz.dart';

import '../../../../../core/error/failures.dart';
import '../repositories/reviews_repository.dart';

class UpdateReview {
  final ReviewsRepository repository;

  UpdateReview(this.repository);

  Future<Either<Failure, String>> call(String reviewId,
      {int? rating, String? body}) {
    return repository.updateReview(reviewId, rating: rating, body: body);
  }
}
