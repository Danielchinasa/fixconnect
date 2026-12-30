import 'package:fix_connect_mobile/core/constants/api_constants.dart';
import 'package:fix_connect_mobile/core/network/api_client.dart';
import 'package:fix_connect_mobile/features/home/data/models/service_category_model.dart';

abstract interface class ServicesRemoteDataSource {
  /// Fetches a page of active service categories from
  /// `GET /service-categories?page=&limit=&search=`.
  Future<PaginatedServices> getCategories({
    int page = 1,
    int limit = 20,
    String? search,
  });
}

class ServicesRemoteDataSourceImpl implements ServicesRemoteDataSource {
  const ServicesRemoteDataSourceImpl(this._api);

  final ApiClient _api;

  @override
  Future<PaginatedServices> getCategories({
    int page = 1,
    int limit = 20,
    String? search,
  }) async {
    final trimmedSearch = search?.trim() ?? '';
    final response = await _api.get<dynamic>(
      ApiConstants.serviceCategories,
      queryParameters: {
        'page': page,
        'limit': limit.clamp(1, 100),
        if (trimmedSearch.isNotEmpty) 'search': trimmedSearch,
      },
    );
    return PaginatedServices.fromJson(
      response.data,
      fallbackPage: page,
      fallbackLimit: limit,
    );
  }
}
