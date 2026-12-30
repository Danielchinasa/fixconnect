/// Domain model for a service category returned by GET /service-categories.
class ServiceCategoryModel {
  final String id;
  final String name;
  final String? iconSvg;
  final String? description;
  final bool isActive;
  final int? artisanCount;
  final DateTime? createdAt;

  const ServiceCategoryModel({
    required this.id,
    required this.name,
    this.iconSvg,
    this.description,
    this.isActive = true,
    this.artisanCount,
    this.createdAt,
  });

  factory ServiceCategoryModel.fromJson(Map<String, dynamic> json) {
    return ServiceCategoryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      iconSvg: json['iconSvg'] as String?,
      description: json['description'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      artisanCount: json['artisanCount'] as int?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (iconSvg != null) 'iconSvg': iconSvg,
    if (description != null) 'description': description,
    'isActive': isActive,
    if (artisanCount != null) 'artisanCount': artisanCount,
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
  };
}

/// Paginated response envelope for GET /service-categories (`{ data, meta }`).
class PaginatedServices {
  final List<ServiceCategoryModel> items;
  final int total;
  final int page;
  final int limit;
  final int totalPages;
  final bool hasNextPage;
  final bool hasPreviousPage;

  const PaginatedServices({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
    required this.hasNextPage,
    required this.hasPreviousPage,
  });

  factory PaginatedServices.fromList(
    List<ServiceCategoryModel> items, {
    int page = 1,
    int limit = 20,
    int? total,
    bool? hasNextPage,
  }) {
    final effectiveTotal = total ?? items.length;
    final effectiveLimit = limit > 0 ? limit : 20;
    final computedTotalPages = effectiveTotal == 0
        ? 1
        : ((effectiveTotal + effectiveLimit - 1) ~/ effectiveLimit);
    final next = hasNextPage ?? (page < computedTotalPages);
    return PaginatedServices(
      items: items,
      total: effectiveTotal,
      page: page,
      limit: effectiveLimit,
      totalPages: computedTotalPages,
      hasNextPage: next,
      hasPreviousPage: page > 1,
    );
  }

  factory PaginatedServices.fromJson(
    dynamic raw, {
    int fallbackPage = 1,
    int fallbackLimit = 20,
  }) {
    if (raw is List) {
      final items = raw
          .whereType<Map<String, dynamic>>()
          .map(ServiceCategoryModel.fromJson)
          .toList();
      return PaginatedServices.fromList(
        items,
        page: fallbackPage,
        limit: fallbackLimit,
        total: items.length,
        hasNextPage: false,
      );
    }

    if (raw is Map<String, dynamic>) {
      final rawItems = raw['data'] ?? raw['items'] ?? const [];
      final items = rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(ServiceCategoryModel.fromJson)
                .toList()
          : <ServiceCategoryModel>[];
      final meta = raw['meta'] as Map<String, dynamic>?;
      final page = (meta?['page'] as num?)?.toInt() ?? fallbackPage;
      final limit = (meta?['limit'] as num?)?.toInt() ?? fallbackLimit;
      final total = (meta?['total'] as num?)?.toInt() ?? items.length;
      final totalPages =
          (meta?['totalPages'] as num?)?.toInt() ??
          (total == 0 ? 1 : ((total + limit - 1) ~/ (limit > 0 ? limit : 20)));
      final hasNextPage =
          meta?['hasNextPage'] as bool? ?? (page < totalPages);
      final hasPreviousPage =
          meta?['hasPreviousPage'] as bool? ?? (page > 1);

      return PaginatedServices(
        items: items,
        total: total,
        page: page,
        limit: limit,
        totalPages: totalPages,
        hasNextPage: hasNextPage,
        hasPreviousPage: hasPreviousPage,
      );
    }

    return PaginatedServices.fromList(
      const [],
      page: fallbackPage,
      limit: fallbackLimit,
      total: 0,
      hasNextPage: false,
    );
  }
}
