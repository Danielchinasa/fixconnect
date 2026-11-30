import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/features/home/data/models/review_model.dart';
import 'package:fix_connect_mobile/features/profile/data/models/my_review.dart';

abstract interface class ReviewsRepository {
  Future<Result<List<MyReview>>> getMyReviews();
  Future<Result<List<ReviewModel>>> getArtisanReviews(String artisanProfileId);
}
