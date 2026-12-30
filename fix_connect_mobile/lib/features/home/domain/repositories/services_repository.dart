import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/features/home/data/models/service_category_model.dart';

abstract interface class ServicesRepository {
  Future<Result<PaginatedServices>> getCategories({
    int page = 1,
    int limit = 20,
    String? search,
  });
}
