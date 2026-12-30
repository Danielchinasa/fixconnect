import 'dart:async';

import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/constants/nigerian_areas_catalog.dart';
import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/core/widgets/city_area_picker_sheet.dart';
import 'package:fix_connect_mobile/features/home/data/models/home_filter.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/services_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FilterSheet extends StatefulWidget {
  final HomeFilter filter;
  final Color primary;
  final List<String> categories;
  final int? totalServicesCount;
  final ServicesCubit? servicesCubit;
  final String? currentCity;
  final void Function(HomeFilter) onApply;
  final VoidCallback onReset;

  const FilterSheet({
    super.key,
    required this.filter,
    required this.primary,
    required this.categories,
    this.totalServicesCount,
    this.servicesCubit,
    this.currentCity,
    required this.onApply,
    required this.onReset,
  });

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late String? _category;
  late double _minRating;
  late bool _verifiedOnly;
  late String? _area;

  static const _ratingOptions = [
    (label: 'Any', value: 0.0),
    (label: '3+', value: 3.0),
    (label: '4+', value: 4.0),
    (label: '4.5+', value: 4.5),
  ];

  @override
  void initState() {
    super.initState();
    _category = widget.filter.category;
    _minRating = widget.filter.minRating;
    _verifiedOnly = widget.filter.verifiedOnly;
    _area = widget.filter.area;
  }

  static const int _initialVisibleServices = 6;

  List<String> get _quickServices {
    final visible = widget.categories.take(_initialVisibleServices).toList();
    if (_category != null &&
        _category!.trim().isNotEmpty &&
        !visible.any((c) => c.toLowerCase() == _category!.toLowerCase())) {
      visible.add(_category!);
    }
    return visible;
  }

  Future<void> _openAllServices() async {
    final picked = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AllServicesPickerSheet(
        services: widget.categories,
        servicesCubit: widget.servicesCubit,
        selectedService: _category,
        primary: widget.primary,
      ),
    );
    if (picked != null && mounted) {
      setState(() => _category = picked.isEmpty ? null : picked);
    }
  }

  List<String> get _quickAreas {
    final city = widget.currentCity?.trim() ?? '';
    if (city.isEmpty) return const [];
    final all = NigerianAreasCatalog.areasForCity(city);
    final names = all.take(8).map((o) => o.area).toList();
    if (_area != null &&
        _area!.trim().isNotEmpty &&
        !names.any((n) => n.toLowerCase() == _area!.toLowerCase())) {
      names.add(_area!);
    }
    return names;
  }

  Future<void> _openMoreAreas() async {
    final city = widget.currentCity?.trim();
    final picked = await showCityAreaPickerSheet(
      context,
      currentLocation: _area != null && city != null ? '$_area, $city' : _area,
      lockedCity: city != null && city.isNotEmpty ? city : null,
      allowOther: true,
      title: city != null && city.isNotEmpty
          ? 'Select Area in $city'
          : 'Select Area',
    );
    if (picked != null && mounted) {
      setState(() => _area = picked.area);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final primary = widget.primary;
    final city = widget.currentCity?.trim() ?? '';
    final quickServices = _quickServices;
    final effectiveServicesTotal =
        widget.totalServicesCount ?? widget.categories.length;
    final hasMoreServices = effectiveServicesTotal > _initialVisibleServices;
    final quickAreas = _quickAreas;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        MediaQuery.of(context).padding.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Title row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Filter Artisans',
                style: AppTextStyles.bodyLargeBold(color: textColor),
              ),
              GestureDetector(
                onTap: widget.onReset,
                child: Text(
                  'Reset',
                  style: AppTextStyles.bodyMediumSemibold(color: primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Services
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Services',
                style: AppTextStyles.bodyMediumBold(color: textColor),
              ),
              if (hasMoreServices)
                GestureDetector(
                  onTap: _openAllServices,
                  child: Text(
                    'See all ($effectiveServicesTotal)',
                    style: AppTextStyles.bodySmallSemibold(color: primary),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (widget.categories.isEmpty)
            Text(
              'Loading services…',
              style: AppTextStyles.bodySmallRegular(
                color: textColor.withValues(alpha: 0.45),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: quickServices.map((cat) {
                final isSelected = _category == cat;
                return GestureDetector(
                  onTap: () =>
                      setState(() => _category = isSelected ? null : cat),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? primary : surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? primary : AppColors.grey300,
                      ),
                    ),
                    child: Text(
                      cat,
                      style: AppTextStyles.bodySmallMedium(
                        color: isSelected ? Colors.white : textColor,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

          const SizedBox(height: 20),

          // Area (scoped to the customer's current city)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                city.isNotEmpty ? 'Area in $city' : 'Area',
                style: AppTextStyles.bodyMediumBold(color: textColor),
              ),
              GestureDetector(
                onTap: _openMoreAreas,
                child: Text(
                  'More areas',
                  style: AppTextStyles.bodySmallSemibold(color: primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              GestureDetector(
                onTap: () => setState(() => _area = null),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _area == null ? primary : surfaceColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _area == null ? primary : AppColors.grey300,
                    ),
                  ),
                  child: Text(
                    'Any',
                    style: AppTextStyles.bodySmallMedium(
                      color: _area == null ? Colors.white : textColor,
                    ),
                  ),
                ),
              ),
              ...quickAreas.map((areaName) {
                final isSelected =
                    _area != null &&
                    _area!.toLowerCase() == areaName.toLowerCase();
                return GestureDetector(
                  onTap: () =>
                      setState(() => _area = isSelected ? null : areaName),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? primary : surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? primary : AppColors.grey300,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: isSelected
                              ? Colors.white
                              : textColor.withValues(alpha: 0.5),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          areaName,
                          style: AppTextStyles.bodySmallMedium(
                            color: isSelected ? Colors.white : textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              if (quickAreas.isEmpty && _area != null)
                GestureDetector(
                  onTap: () => setState(() => _area = null),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: primary),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _area!,
                          style: AppTextStyles.bodySmallMedium(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 20),

          // Min Rating
          Text(
            'Minimum Rating',
            style: AppTextStyles.bodyMediumBold(color: textColor),
          ),
          const SizedBox(height: 10),
          Row(
            children: _ratingOptions.map((opt) {
              final isSelected = _minRating == opt.value;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _minRating = opt.value),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? primary : surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? primary : AppColors.grey300,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (opt.value > 0) ...[
                          const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFFFB800),
                            size: 14,
                          ),
                          const SizedBox(width: 3),
                        ],
                        Text(
                          opt.label,
                          style: AppTextStyles.bodySmallMedium(
                            color: isSelected
                                ? Theme.of(context).colorScheme.surface
                                : textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 20),

          // Verified only
          GestureDetector(
            onTap: () => setState(() => _verifiedOnly = !_verifiedOnly),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: _verifiedOnly ? primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: _verifiedOnly ? primary : AppColors.grey400,
                    ),
                  ),
                  child: _verifiedOnly
                      ? const Icon(Icons.check, color: Colors.white, size: 14)
                      : null,
                ),
                const SizedBox(width: 10),
                Text(
                  'Verified artisans only',
                  style: AppTextStyles.bodyMediumMedium(color: textColor),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Apply Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () => widget.onApply(
                HomeFilter(
                  category: _category,
                  minRating: _minRating,
                  verifiedOnly: _verifiedOnly,
                  area: _area,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                'Apply Filters',
                style: AppTextStyles.header4Bold(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AllServicesPickerSheet extends StatefulWidget {
  final List<String> services;
  final ServicesCubit? servicesCubit;
  final String? selectedService;
  final Color primary;

  const _AllServicesPickerSheet({
    required this.services,
    this.servicesCubit,
    required this.selectedService,
    required this.primary,
  });

  @override
  State<_AllServicesPickerSheet> createState() =>
      _AllServicesPickerSheetState();
}

class _AllServicesPickerSheetState extends State<_AllServicesPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  Timer? _searchDebounce;
  int _searchSeq = 0;
  List<String> _remoteSearchNames = const [];
  int _searchPage = 1;
  bool _searchHasNextPage = false;
  bool _isSearchingRemote = false;
  bool _isLoadingMoreSearch = false;

  bool get _hasRemote => widget.servicesCubit != null;
  bool get _isSearching => _query.trim().isNotEmpty;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _searchDebounce?.cancel();
    final trimmed = value.trim();
    if (!_hasRemote) {
      setState(() => _query = value);
      return;
    }
    if (trimmed.isEmpty) {
      _searchSeq++;
      setState(() {
        _query = '';
        _remoteSearchNames = const [];
        _searchPage = 1;
        _searchHasNextPage = false;
        _isSearchingRemote = false;
        _isLoadingMoreSearch = false;
      });
      return;
    }
    setState(() {
      _query = value;
      _isSearchingRemote = true;
    });
    _searchDebounce = Timer(
      const Duration(milliseconds: 300),
      () => _runRemoteSearch(trimmed),
    );
  }

  Future<void> _runRemoteSearch(String query) async {
    final cubit = widget.servicesCubit;
    if (cubit == null) return;
    final seq = ++_searchSeq;
    final result = await cubit.fetchPage(
      page: 1,
      limit: ServicesCubit.defaultPageSize,
      search: query,
    );
    if (!mounted || seq != _searchSeq) return;
    switch (result) {
      case Ok(:final value):
        setState(() {
          _remoteSearchNames = value.items.map((c) => c.name).toList();
          _searchPage = value.page;
          _searchHasNextPage = value.hasNextPage;
          _isSearchingRemote = false;
          _isLoadingMoreSearch = false;
        });
      case Err():
        setState(() {
          _isSearchingRemote = false;
          _isLoadingMoreSearch = false;
        });
    }
  }

  Future<void> _loadMoreSearch() async {
    final cubit = widget.servicesCubit;
    if (cubit == null ||
        _isLoadingMoreSearch ||
        _isSearchingRemote ||
        !_searchHasNextPage ||
        !_isSearching) {
      return;
    }
    final seq = _searchSeq;
    setState(() => _isLoadingMoreSearch = true);
    final result = await cubit.fetchPage(
      page: _searchPage + 1,
      limit: ServicesCubit.defaultPageSize,
      search: _query.trim(),
    );
    if (!mounted || seq != _searchSeq) return;
    switch (result) {
      case Ok(:final value):
        final seen = _remoteSearchNames.toSet();
        setState(() {
          _remoteSearchNames = [
            ..._remoteSearchNames,
            for (final c in value.items)
              if (seen.add(c.name)) c.name,
          ];
          _searchPage = value.page;
          _searchHasNextPage = value.hasNextPage;
          _isLoadingMoreSearch = false;
        });
      case Err():
        setState(() => _isLoadingMoreSearch = false);
    }
  }

  Widget _buildContent(
    BuildContext context,
    List<String> baseServices, {
    required bool hasNextPage,
    required bool isLoadingMore,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final bgColor = isDark
        ? AppColors.darkBackground
        : AppColors.lightBackground;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final primary = widget.primary;

    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? baseServices
        : _hasRemote
        ? _remoteSearchNames
        : baseServices.where((s) => s.toLowerCase().contains(q)).toList();
    final showNextPage = _isSearching ? _searchHasNextPage : hasNextPage;
    final showLoadingMore = _isSearching ? _isLoadingMoreSearch : isLoadingMore;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scrollController) => Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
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
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Text(
                      'All Services',
                      style: AppTextStyles.header4Bold(color: textColor),
                    ),
                    const Spacer(),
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
                          color: textColor.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.1)
                          : Colors.black.withValues(alpha: 0.08),
                    ),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: _onQueryChanged,
                    style: AppTextStyles.bodyMediumRegular(color: textColor),
                    decoration: InputDecoration(
                      hintText: 'Search services…',
                      hintStyle: AppTextStyles.bodyMediumRegular(
                        color: textColor.withValues(alpha: 0.4),
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: primary,
                        size: 20,
                      ),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: textColor.withValues(alpha: 0.45),
                              ),
                              onPressed: () {
                                _searchCtrl.clear();
                                _onQueryChanged('');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Divider(height: 1, color: textColor.withValues(alpha: 0.08)),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (_hasRemote &&
                        notification.metrics.maxScrollExtent > 0 &&
                        notification.metrics.pixels >=
                            notification.metrics.maxScrollExtent - 200) {
                      if (_isSearching) {
                        _loadMoreSearch();
                      } else {
                        widget.servicesCubit?.loadMore();
                      }
                    }
                    return false;
                  },
                  child: ListView(
                    controller: scrollController,
                    padding: EdgeInsets.fromLTRB(
                      20,
                      6,
                      20,
                      MediaQuery.of(context).padding.bottom + 16,
                    ),
                    children: [
                      if (q.isEmpty)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Any service',
                            style: AppTextStyles.bodyMediumSemibold(
                              color: textColor,
                            ),
                          ),
                          trailing: widget.selectedService == null
                              ? Icon(Icons.check_rounded, color: primary)
                              : null,
                          onTap: () => Navigator.of(context).pop(''),
                        ),
                      if (_hasRemote &&
                          _isSearching &&
                          _isSearchingRemote &&
                          filtered.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Center(
                            child: CircularProgressIndicator(color: primary),
                          ),
                        )
                      else if (filtered.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Center(
                            child: Text(
                              'No matching services found',
                              style: AppTextStyles.bodyMediumRegular(
                                color: textColor.withValues(alpha: 0.55),
                              ),
                            ),
                          ),
                        )
                      else ...[
                        ...filtered.map((service) {
                          final isSelected =
                              widget.selectedService?.toLowerCase() ==
                              service.toLowerCase();
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              service,
                              style: AppTextStyles.bodyMediumMedium(
                                color: isSelected ? primary : textColor,
                              ),
                            ),
                            trailing: isSelected
                                ? Icon(Icons.check_rounded, color: primary)
                                : null,
                            onTap: () => Navigator.of(context).pop(service),
                          );
                        }),
                        if (_hasRemote && (showLoadingMore || showNextPage))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Center(
                              child: showLoadingMore
                                  ? SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: primary,
                                      ),
                                    )
                                  : OutlinedButton.icon(
                                      onPressed: _isSearching
                                          ? _loadMoreSearch
                                          : () => widget.servicesCubit
                                                ?.loadMore(),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: primary,
                                        side: BorderSide(
                                          color: primary.withValues(
                                            alpha: 0.35,
                                          ),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.expand_more_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Load more services'),
                                    ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = widget.servicesCubit;
    if (cubit == null) {
      return _buildContent(
        context,
        widget.services,
        hasNextPage: false,
        isLoadingMore: false,
      );
    }
    return BlocBuilder<ServicesCubit, ServicesCubitState>(
      bloc: cubit,
      builder: (context, state) {
        final names = state is ServicesLoaded
            ? state.categories.map((c) => c.name).toList()
            : widget.services;
        return _buildContent(
          context,
          names,
          hasNextPage: state is ServicesLoaded && state.hasNextPage,
          isLoadingMore: state is ServicesLoaded && state.isLoadingMore,
        );
      },
    );
  }
}
