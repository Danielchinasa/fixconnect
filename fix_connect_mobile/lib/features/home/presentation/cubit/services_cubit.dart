import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/features/home/data/models/service_category_model.dart';
import 'package:fix_connect_mobile/features/home/domain/repositories/services_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// ── States ────────────────────────────────────────────────────────────────────

sealed class ServicesCubitState {
  const ServicesCubitState();
}

class ServicesInitial extends ServicesCubitState {
  const ServicesInitial();
}

class ServicesLoading extends ServicesCubitState {
  const ServicesLoading();
}

class ServicesLoaded extends ServicesCubitState {
  const ServicesLoaded(
    this.categories, {
    this.page = 1,
    this.limit = ServicesCubit.defaultPageSize,
    this.total = 0,
    this.hasNextPage = false,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<ServiceCategoryModel> categories;
  final int page;
  final int limit;
  final int total;
  final bool hasNextPage;
  final bool isLoadingMore;
  final String? loadMoreError;

  int get effectiveTotal => total > 0 ? total : categories.length;

  ServicesLoaded copyWith({
    List<ServiceCategoryModel>? categories,
    int? page,
    int? limit,
    int? total,
    bool? hasNextPage,
    bool? isLoadingMore,
    String? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return ServicesLoaded(
      categories ?? this.categories,
      page: page ?? this.page,
      limit: limit ?? this.limit,
      total: total ?? this.total,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: clearLoadMoreError
          ? null
          : (loadMoreError ?? this.loadMoreError),
    );
  }
}

class ServicesError extends ServicesCubitState {
  const ServicesError(this.message);
  final String message;
}

// ── Cubit ─────────────────────────────────────────────────────────────────────

class ServicesCubit extends Cubit<ServicesCubitState> {
  ServicesCubit(this._repository) : super(const ServicesInitial());

  static const int defaultPageSize = 20;

  final ServicesRepository _repository;

  /// Loads page 1 of active service categories (`?page=1&limit=20`).
  Future<void> load({int limit = defaultPageSize}) async {
    if (state is! ServicesLoaded) {
      emit(const ServicesLoading());
    }
    final result = await _repository.getCategories(page: 1, limit: limit);
    switch (result) {
      case Ok(:final value):
        emit(
          ServicesLoaded(
            value.items,
            page: value.page,
            limit: value.limit,
            total: value.total,
            hasNextPage: value.hasNextPage,
          ),
        );
      case Err(:final failure):
        if (state is! ServicesLoaded) {
          emit(ServicesError(failure.message));
        }
    }
  }

  /// Appends the next page of service categories when [ServicesLoaded.hasNextPage]
  /// is true. Safe to call repeatedly from scroll listeners.
  Future<void> loadMore() async {
    final current = state;
    if (current is! ServicesLoaded ||
        !current.hasNextPage ||
        current.isLoadingMore) {
      return;
    }

    emit(current.copyWith(isLoadingMore: true, clearLoadMoreError: true));
    final nextPage = current.page + 1;
    final result = await _repository.getCategories(
      page: nextPage,
      limit: current.limit,
    );

    final latest = state;
    if (latest is! ServicesLoaded) return;

    switch (result) {
      case Ok(:final value):
        final seen = <String>{for (final c in latest.categories) c.id};
        final merged = [
          ...latest.categories,
          for (final c in value.items)
            if (seen.add(c.id)) c,
        ];
        emit(
          latest.copyWith(
            categories: merged,
            page: value.page,
            limit: value.limit,
            total: value.total,
            hasNextPage: value.hasNextPage,
            isLoadingMore: false,
            clearLoadMoreError: true,
          ),
        );
      case Err(:final failure):
        emit(
          latest.copyWith(
            isLoadingMore: false,
            loadMoreError: failure.message,
          ),
        );
    }
  }

  /// Fetches an isolated paginated/searched page without mutating the shared
  /// main categories state (e.g. for server-side `?search=` queries).
  Future<Result<PaginatedServices>> fetchPage({
    int page = 1,
    int limit = defaultPageSize,
    String? search,
  }) {
    return _repository.getCategories(
      page: page,
      limit: limit,
      search: search,
    );
  }
}
