import 'dart:async';

import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:fix_connect_mobile/core/widgets/network_svg_icon.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/home/data/models/service_category_model.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/my_artisan_profile_cubit.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/services_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ManageArtisanCategoriesSheet extends StatefulWidget {
  final ArtisanModel artisan;

  const ManageArtisanCategoriesSheet({super.key, required this.artisan});

  @override
  State<ManageArtisanCategoriesSheet> createState() =>
      _ManageArtisanCategoriesSheetState();
}

class _ManageArtisanCategoriesSheetState
    extends State<ManageArtisanCategoriesSheet> {
  late final List<String> _selectedIds;
  late final Map<String, String> _selectedNamesById;
  bool _showLimitNotice = false;

  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  Timer? _searchDebounce;
  int _searchSeq = 0;
  List<ServiceCategoryModel> _searchItems = const [];
  int _searchPage = 1;
  bool _searchHasNextPage = false;
  bool _isSearchingRemote = false;
  bool _isLoadingMoreSearch = false;
  String? _searchError;

  bool get _isSearching => _searchQuery.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _selectedIds = widget.artisan.categories
        .map((c) => c.id)
        .toSet()
        .take(ArtisanModel.maxCategories)
        .toList();
    _selectedNamesById = {
      for (final c in widget.artisan.categories) c.id: c.name,
    };
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _toggle(ServiceCategoryModel cat) {
    final id = cat.id;
    _selectedNamesById[id] = cat.name;
    if (_selectedIds.contains(id)) {
      setState(() {
        _selectedIds.remove(id);
        _showLimitNotice = false;
      });
      return;
    }
    if (_selectedIds.length >= ArtisanModel.maxCategories) {
      setState(() => _showLimitNotice = true);
      return;
    }
    setState(() {
      _selectedIds.add(id);
      _showLimitNotice = false;
    });
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _searchSeq++;
      setState(() {
        _searchQuery = '';
        _searchItems = const [];
        _searchPage = 1;
        _searchHasNextPage = false;
        _isSearchingRemote = false;
        _isLoadingMoreSearch = false;
        _searchError = null;
      });
      return;
    }
    setState(() {
      _searchQuery = value;
      _isSearchingRemote = true;
      _searchError = null;
    });
    _searchDebounce = Timer(
      const Duration(milliseconds: 300),
      () => _runRemoteSearch(trimmed),
    );
  }

  Future<void> _runRemoteSearch(String query) async {
    final seq = ++_searchSeq;
    final result = await context.read<ServicesCubit>().fetchPage(
      page: 1,
      limit: ServicesCubit.defaultPageSize,
      search: query,
    );
    if (!mounted || seq != _searchSeq) return;
    switch (result) {
      case Ok(:final value):
        setState(() {
          _searchItems = value.items;
          _searchPage = value.page;
          _searchHasNextPage = value.hasNextPage;
          _isSearchingRemote = false;
          _isLoadingMoreSearch = false;
          _searchError = null;
        });
      case Err(:final failure):
        setState(() {
          _isSearchingRemote = false;
          _isLoadingMoreSearch = false;
          _searchError = failure.message;
        });
    }
  }

  Future<void> _loadMoreSearch() async {
    if (_isLoadingMoreSearch ||
        _isSearchingRemote ||
        !_searchHasNextPage ||
        !_isSearching) {
      return;
    }
    final seq = _searchSeq;
    setState(() {
      _isLoadingMoreSearch = true;
      _searchError = null;
    });
    final result = await context.read<ServicesCubit>().fetchPage(
      page: _searchPage + 1,
      limit: ServicesCubit.defaultPageSize,
      search: _searchQuery.trim(),
    );
    if (!mounted || seq != _searchSeq) return;
    switch (result) {
      case Ok(:final value):
        final seen = <String>{for (final c in _searchItems) c.id};
        setState(() {
          _searchItems = [
            ..._searchItems,
            for (final c in value.items)
              if (seen.add(c.id)) c,
          ];
          _searchPage = value.page;
          _searchHasNextPage = value.hasNextPage;
          _isLoadingMoreSearch = false;
          _searchError = null;
        });
      case Err(:final failure):
        setState(() {
          _isLoadingMoreSearch = false;
          _searchError = failure.message;
        });
    }
  }

  Future<void> _save() async {
    if (_selectedIds.isEmpty) return;

    final isDark = context.isDark;
    final textColor = context.textColor;
    final primary = context.primary;
    final bgColor = isDark
        ? AppColors.darkBackground
        : AppColors.lightBackground;

    final servicesState = context.read<ServicesCubit>().state;
    final allCategories = servicesState is ServicesLoaded
        ? servicesState.categories
        : <ServiceCategoryModel>[];
    final byId = <String, String>{
      ..._selectedNamesById,
      for (final c in allCategories) c.id: c.name,
      for (final c in _searchItems) c.id: c.name,
    };
    final selectedNames = _selectedIds
        .map((id) => byId[id] ?? 'Service')
        .toList();

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              selectedNames.length == 1
                  ? 'Confirm Service'
                  : 'Confirm Services',
              style: AppTextStyles.header4Bold(color: textColor),
            ),
            const SizedBox(height: 8),
            Text(
              selectedNames.length == 1
                  ? 'Set "${selectedNames.first}" as your service?'
                  : 'Set these ${selectedNames.length} services on your profile?',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMediumRegular(
                color: textColor.withValues(alpha: 0.6),
              ),
            ),
            if (selectedNames.length > 1) ...[
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: selectedNames
                    .map(
                      (name) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          name,
                          style: AppTextStyles.bodySmallSemibold(
                            color: primary,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      side: BorderSide(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.15)
                            : Colors.black.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Text(
                      'Cancel',
                      style: AppTextStyles.bodyMediumSemibold(color: textColor),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Confirm',
                      style: AppTextStyles.bodyMediumSemibold(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      context.read<MyArtisanProfileCubit>().updateCategories(
        List<String>.from(_selectedIds),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final textColor = context.textColor;
    final primary = context.primary;
    final bgColor = isDark
        ? AppColors.darkBackground
        : AppColors.lightBackground;
    final surfaceColor = context.surfaceColor;
    final limitReached = _selectedIds.length >= ArtisanModel.maxCategories;

    return BlocBuilder<ServicesCubit, ServicesCubitState>(
      builder: (context, servicesState) {
        final List<ServiceCategoryModel> allCategories =
            servicesState is ServicesLoaded ? servicesState.categories : [];
        final displayed = _isSearching ? _searchItems : allCategories;
        final hasNextPage = _isSearching
            ? _searchHasNextPage
            : (servicesState is ServicesLoaded && servicesState.hasNextPage);
        final isLoadingMore = _isSearching
            ? _isLoadingMoreSearch
            : (servicesState is ServicesLoaded && servicesState.isLoadingMore);
        final loadMoreError = _isSearching
            ? (_searchItems.isNotEmpty ? _searchError : null)
            : (servicesState is ServicesLoaded
                  ? servicesState.loadMoreError
                  : null);

        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.5,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, scrollController) => Container(
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Column(
              children: [
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification.metrics.maxScrollExtent > 0 &&
                          notification.metrics.pixels >=
                              notification.metrics.maxScrollExtent - 220) {
                        if (_isSearching) {
                          _loadMoreSearch();
                        } else {
                          context.read<ServicesCubit>().loadMore();
                        }
                      }
                      return false;
                    },
                    child: CustomScrollView(
                      controller: scrollController,
                      slivers: [
                        // Handle + title + search
                        SliverToBoxAdapter(
                          child: Column(
                            children: [
                              const SizedBox(height: 12),
                              Container(
                                width: 40,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: AppColors.grey300,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Manage Services',
                                            style: AppTextStyles.header4Bold(
                                              color: textColor,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${_selectedIds.length}/${ArtisanModel.maxCategories} selected · Choose up to ${ArtisanModel.maxCategories}',
                                            style:
                                                AppTextStyles.bodySmallRegular(
                                                  color: textColor.withValues(
                                                    alpha: 0.55,
                                                  ),
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    GestureDetector(
                                      onTap: () => Navigator.of(context).pop(),
                                      child: Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: surfaceColor,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.close_rounded,
                                          size: 18,
                                          color: textColor.withValues(
                                            alpha: 0.6,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_showLimitNotice)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    12,
                                    20,
                                    0,
                                  ),
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFFFFB800,
                                      ).withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(
                                          0xFFFFB800,
                                        ).withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.info_outline_rounded,
                                          size: 16,
                                          color: Color(0xFFB07C00),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Maximum of ${ArtisanModel.maxCategories} services reached. Deselect one to pick another.',
                                            style:
                                                AppTextStyles.bodySmallMedium(
                                                  color: isDark
                                                      ? const Color(0xFFFFD66B)
                                                      : const Color(0xFF7A5500),
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              if (allCategories.length > 6 ||
                                  hasNextPage ||
                                  _isSearching)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    12,
                                    20,
                                    0,
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: surfaceColor,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isDark
                                            ? Colors.white.withValues(
                                                alpha: 0.1,
                                              )
                                            : Colors.black.withValues(
                                                alpha: 0.08,
                                              ),
                                      ),
                                    ),
                                    child: TextField(
                                      controller: _searchCtrl,
                                      onChanged: _onSearchChanged,
                                      style: AppTextStyles.bodyMediumRegular(
                                        color: textColor,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Search services…',
                                        hintStyle:
                                            AppTextStyles.bodyMediumRegular(
                                              color: textColor.withValues(
                                                alpha: 0.4,
                                              ),
                                            ),
                                        prefixIcon: Icon(
                                          Icons.search_rounded,
                                          color: primary,
                                          size: 20,
                                        ),
                                        suffixIcon: _searchQuery.isNotEmpty
                                            ? IconButton(
                                                icon: Icon(
                                                  Icons.close_rounded,
                                                  size: 18,
                                                  color: textColor.withValues(
                                                    alpha: 0.45,
                                                  ),
                                                ),
                                                onPressed: () {
                                                  _searchCtrl.clear();
                                                  _onSearchChanged('');
                                                },
                                              )
                                            : null,
                                        border: InputBorder.none,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 12,
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 12),
                              Divider(
                                height: 1,
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.07)
                                    : Colors.black.withValues(alpha: 0.06),
                              ),
                            ],
                          ),
                        ),

                        // Category list
                        if (!_isSearching && allCategories.isEmpty)
                          SliverFillRemaining(
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircularProgressIndicator(color: primary),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Loading services…',
                                    style: AppTextStyles.bodySmallRegular(
                                      color: textColor.withValues(alpha: 0.5),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else if (_isSearching &&
                            _isSearchingRemote &&
                            _searchItems.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: CircularProgressIndicator(color: primary),
                            ),
                          )
                        else if (displayed.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  _searchError != null
                                      ? 'Could not search services. Try again.'
                                      : 'No matching services found',
                                  style: AppTextStyles.bodyMediumRegular(
                                    color: textColor.withValues(alpha: 0.55),
                                  ),
                                ),
                              ),
                            ),
                          )
                        else ...[
                          SliverList.builder(
                            itemCount: displayed.length,
                            itemBuilder: (context, i) {
                              final cat = displayed[i];
                              final isSelected = _selectedIds.contains(cat.id);
                              final isDimmed = limitReached && !isSelected;
                              return InkWell(
                                onTap: () => _toggle(cat),
                                child: AnimatedOpacity(
                                  duration: const Duration(milliseconds: 180),
                                  opacity: isDimmed ? 0.5 : 1.0,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 14,
                                    ),
                                    child: Row(
                                      children: [
                                        // Category icon bg
                                        Container(
                                          width: 42,
                                          height: 42,
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? primary.withValues(
                                                    alpha: 0.12,
                                                  )
                                                : surfaceColor,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: isSelected
                                                  ? primary.withValues(
                                                      alpha: 0.4,
                                                    )
                                                  : isDark
                                                  ? Colors.white.withValues(
                                                      alpha: 0.07,
                                                    )
                                                  : Colors.black.withValues(
                                                      alpha: 0.06,
                                                    ),
                                            ),
                                          ),
                                          child: Icon(
                                            NetworkSvgIcon.iconForCategory(
                                              cat.name,
                                            ),
                                            size: 18,
                                            color: isSelected
                                                ? primary
                                                : textColor.withValues(
                                                    alpha: 0.45,
                                                  ),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                cat.name,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style:
                                                    AppTextStyles.bodyMediumSemibold(
                                                      color: textColor,
                                                    ),
                                              ),
                                              if (cat.description != null &&
                                                  cat.description!.isNotEmpty)
                                                Text(
                                                  cat.description!,
                                                  style:
                                                      AppTextStyles.bodySmallRegular(
                                                        color: textColor
                                                            .withValues(
                                                              alpha: 0.55,
                                                            ),
                                                      ),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 200,
                                          ),
                                          width: 24,
                                          height: 24,
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? primary
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              7,
                                            ),
                                            border: Border.all(
                                              color: isSelected
                                                  ? primary
                                                  : textColor.withValues(
                                                      alpha: 0.25,
                                                    ),
                                              width: 2,
                                            ),
                                          ),
                                          child: isSelected
                                              ? const Icon(
                                                  Icons.check,
                                                  size: 15,
                                                  color: Colors.white,
                                                )
                                              : null,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          if (isLoadingMore ||
                              loadMoreError != null ||
                              hasNextPage)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 14,
                                ),
                                child: Center(
                                  child: isLoadingMore
                                      ? SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: primary,
                                          ),
                                        )
                                      : loadMoreError != null
                                      ? TextButton.icon(
                                          onPressed: _isSearching
                                              ? _loadMoreSearch
                                              : () => context
                                                    .read<ServicesCubit>()
                                                    .loadMore(),
                                          icon: const Icon(
                                            Icons.refresh_rounded,
                                            size: 16,
                                          ),
                                          label: const Text(
                                            'Retry loading more',
                                          ),
                                        )
                                      : OutlinedButton.icon(
                                          onPressed: _isSearching
                                              ? _loadMoreSearch
                                              : () => context
                                                    .read<ServicesCubit>()
                                                    .loadMore(),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: primary,
                                            side: BorderSide(
                                              color: primary.withValues(
                                                alpha: 0.35,
                                              ),
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                          ),
                                          icon: const Icon(
                                            Icons.expand_more_rounded,
                                            size: 18,
                                          ),
                                          label: const Text(
                                            'Load more services',
                                          ),
                                        ),
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),

                // ── Floating save button ──────────────────────────────────
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    12,
                    20,
                    MediaQuery.of(context).padding.bottom + 20,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _selectedIds.isEmpty ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        disabledBackgroundColor: primary.withValues(alpha: 0.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        _selectedIds.isEmpty
                            ? 'Select at least 1 Service'
                            : _selectedIds.length == 1
                            ? 'Save Service'
                            : 'Save ${_selectedIds.length} Services',
                        style: AppTextStyles.bodyLargeBold(color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
