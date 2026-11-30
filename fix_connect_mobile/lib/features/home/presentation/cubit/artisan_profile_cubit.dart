import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/home/data/models/review_model.dart';
import 'package:fix_connect_mobile/features/home/domain/repositories/artisans_repository.dart';
import 'package:fix_connect_mobile/features/profile/domain/repositories/reviews_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// ── States ──────────────────────────────────────────────────────────────────

sealed class ArtisanProfileState {
  const ArtisanProfileState();
}

class ArtisanProfileInitial extends ArtisanProfileState {
  const ArtisanProfileInitial();
}

class ArtisanProfileLoading extends ArtisanProfileState {
  const ArtisanProfileLoading();
}

class ArtisanProfileLoaded extends ArtisanProfileState {
  final ArtisanModel artisan;
  final List<ReviewModel> reviews;
  const ArtisanProfileLoaded(this.artisan, {this.reviews = const []});
}

class ArtisanProfileError extends ArtisanProfileState {
  final String message;
  const ArtisanProfileError(this.message);
}

// ── Cubit ────────────────────────────────────────────────────────────────────

class ArtisanProfileCubit extends Cubit<ArtisanProfileState> {
  ArtisanProfileCubit(this._artisansRepository, this._reviewsRepository)
    : super(const ArtisanProfileInitial());

  final ArtisansRepository _artisansRepository;
  final ReviewsRepository _reviewsRepository;

  Future<void> load(String id) async {
    emit(const ArtisanProfileLoading());
    final results = await Future.wait([
      _artisansRepository.getById(id),
      _reviewsRepository.getArtisanReviews(id),
    ]);

    final artisanResult = results[0] as Result<ArtisanModel>;
    if (artisanResult case Err(:final failure)) {
      emit(ArtisanProfileError(failure.message));
      return;
    }
    final artisan = (artisanResult as Ok<ArtisanModel>).value;

    final reviewsResult = results[1] as Result<List<ReviewModel>>;
    final reviews = reviewsResult is Ok<List<ReviewModel>>
        ? (reviewsResult).value
        : <ReviewModel>[];

    emit(ArtisanProfileLoaded(artisan, reviews: reviews));
  }
}
