import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/features/home/data/models/review_model.dart';
import 'package:fix_connect_mobile/features/profile/data/models/my_review.dart';
import 'package:fix_connect_mobile/features/profile/domain/repositories/reviews_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class ReviewsState {
  const ReviewsState();
}

class ReviewsInitial extends ReviewsState {
  const ReviewsInitial();
}

class ReviewsLoading extends ReviewsState {
  const ReviewsLoading();
}

class ReviewsLoaded extends ReviewsState {
  const ReviewsLoaded(this.reviews, {this.artisanReviews = const []});

  final List<MyReview> reviews;

  /// Populated when [ReviewsCubit.loadArtisanReviews] is used.
  final List<ReviewModel> artisanReviews;
}

class ReviewsError extends ReviewsState {
  const ReviewsError(this.message, {this.reviews = const []});

  final String message;
  final List<MyReview> reviews;
}

class ReviewsCubit extends Cubit<ReviewsState> {
  ReviewsCubit(this._repository) : super(const ReviewsInitial());

  final ReviewsRepository _repository;

  /// Loads reviews written by the current user (customer) via GET /reviews/my.
  Future<void> load() async {
    emit(const ReviewsLoading());
    final result = await _repository.getMyReviews();
    switch (result) {
      case Ok(:final value):
        emit(ReviewsLoaded(value));
      case Err(:final failure):
        emit(ReviewsError(failure.message));
    }
  }

  /// Loads reviews received by the artisan via GET /reviews/artisan/[id].
  Future<void> loadArtisanReviews(String artisanProfileId) async {
    emit(const ReviewsLoading());
    final result = await _repository.getArtisanReviews(artisanProfileId);
    switch (result) {
      case Ok(:final value):
        emit(ReviewsLoaded(const [], artisanReviews: value));
      case Err(:final failure):
        emit(ReviewsError(failure.message));
    }
  }
}
