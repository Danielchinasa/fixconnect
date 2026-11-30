import 'package:fix_connect_mobile/core/network/api_client.dart';
import 'package:fix_connect_mobile/features/home/data/models/review_model.dart';
import 'package:fix_connect_mobile/features/profile/data/models/my_review.dart';
import 'package:flutter/foundation.dart';

abstract interface class ReviewsRemoteDataSource {
  Future<List<MyReview>> getMyReviews();
  Future<List<ReviewModel>> getArtisanReviews(String artisanProfileId);
}

class ReviewsRemoteDataSourceImpl implements ReviewsRemoteDataSource {
  const ReviewsRemoteDataSourceImpl(this._api);

  final ApiClient _api;

  List<T> _parseList<T>(
    dynamic body,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    List<dynamic> list = [];
    if (body is List) {
      list = body;
    } else if (body is Map<String, dynamic>) {
      for (final key in ['data', 'reviews', 'items']) {
        if (body[key] is List) {
          list = body[key] as List;
          break;
        }
      }
    }
    return list.whereType<Map<String, dynamic>>().map(fromJson).toList();
  }

  @override
  Future<List<MyReview>> getMyReviews() async {
    final response = await _api.get<dynamic>('/reviews/my');
    return _parseList(response.data, MyReview.fromJson);
  }

  @override
  Future<List<ReviewModel>> getArtisanReviews(String artisanProfileId) async {
    final response = await _api.get<dynamic>(
      '/reviews/artisan/$artisanProfileId',
    );
    // TODO: remove debug log
    debugPrint('🔍 artisan reviews response: ${response.data}');
    return _parseList(response.data, ReviewModel.fromJson);
  }
}
