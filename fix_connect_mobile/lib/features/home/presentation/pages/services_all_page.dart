import 'dart:async';

import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/features/home/data/models/service_category_model.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/services_cubit.dart';
import 'package:fix_connect_mobile/core/widgets/network_svg_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ServicesAllPage extends StatefulWidget {
  const ServicesAllPage({super.key});

  @override
  State<ServicesAllPage> createState() => _ServicesAllPageState();
}

class _ServicesAllPageState extends State<ServicesAllPage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _searchQuery = '';
  Timer? _searchDebounce;
  int _searchSeq = 0;
  List<ServiceCategoryModel> _searchItems = const [];
  int _searchPage = 1;
  int _searchTotal = 0;
  bool _searchHasNextPage = false;
  bool _isSearchingRemote = false;
  bool _isLoadingMoreSearch = false;
  String? _searchError;
  late AnimationController _animController;

  bool get _isSearching => _searchQuery.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.maxScrollExtent <= 0) return;
    if (pos.pixels >= pos.maxScrollExtent - 280) {
      if (_isSearching) {
        _loadMoreSearch();
      } else {
        context.read<ServicesCubit>().loadMore();
      }
    }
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
        _searchTotal = 0;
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
          _searchTotal = value.total;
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
    final query = _searchQuery.trim();
    setState(() {
      _isLoadingMoreSearch = true;
      _searchError = null;
    });
    final result = await context.read<ServicesCubit>().fetchPage(
      page: _searchPage + 1,
      limit: ServicesCubit.defaultPageSize,
      search: query,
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
          _searchTotal = value.total;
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final primary = theme.colorScheme.primary;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;

    return BlocBuilder<ServicesCubit, ServicesCubitState>(
      builder: (context, state) {
        final categories = state is ServicesLoaded
            ? state.categories
            : <ServiceCategoryModel>[];
        final totalCount = state is ServicesLoaded
            ? state.effectiveTotal
            : categories.length;
        final displayed = _isSearching ? _searchItems : categories;
        final resultTotal = _isSearching
            ? (_searchTotal > 0 ? _searchTotal : displayed.length)
            : totalCount;
        final hasNextPage = _isSearching
            ? _searchHasNextPage
            : (state is ServicesLoaded && state.hasNextPage);
        final isLoadingMore = _isSearching
            ? _isLoadingMoreSearch
            : (state is ServicesLoaded && state.isLoadingMore);
        final loadMoreError = _isSearching
            ? (_searchItems.isNotEmpty ? _searchError : null)
            : (state is ServicesLoaded ? state.loadMoreError : null);

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: RefreshIndicator(
            color: primary,
            onRefresh: () => _isSearching
                ? _runRemoteSearch(_searchQuery.trim())
                : context.read<ServicesCubit>().load(),
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                // ── Gradient App Bar ────────────────────────────────────────
                SliverAppBar(
                  pinned: true,
                  expandedHeight: 170,
                  backgroundColor: theme.scaffoldBackgroundColor,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  automaticallyImplyLeading: false,
                  flexibleSpace: FlexibleSpaceBar(
                    collapseMode: CollapseMode.parallax,
                    background: _HeaderBackground(
                      isDark: isDark,
                      primary: primary,
                      textColor: textColor,
                      totalCount: totalCount,
                    ),
                  ),
                  title: _CollapsedTitle(textColor: textColor),
                ),

                // ── Sticky Search Bar ───────────────────────────────────────
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _StickySearchBarDelegate(
                    controller: _searchController,
                    searchQuery: _searchQuery,
                    bgColor: theme.scaffoldBackgroundColor,
                    surfaceColor: surfaceColor,
                    textColor: textColor,
                    primary: primary,
                    onChanged: _onSearchChanged,
                    onClear: () {
                      _searchController.clear();
                      _onSearchChanged('');
                    },
                  ),
                ),

                SliverToBoxAdapter(child: AppGaps.h8),

                // ── Loading / Error ─────────────────────────────────────────
                if (!_isSearching &&
                    (state is ServicesLoading || state is ServicesInitial))
                  const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (!_isSearching && state is ServicesError)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Container(
                        margin: EdgeInsets.symmetric(
                          horizontal: AppSpacing.custom24,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 28,
                        ),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.custom20,
                          ),
                          border: Border.all(
                            color: textColor.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.wifi_off_rounded,
                                color: primary,
                                size: 28,
                              ),
                            ),
                            AppGaps.h16,
                            Text(
                              'Unable to load services',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodyLargeBold(
                                color: textColor,
                              ),
                            ),
                            AppGaps.h8,
                            Text(
                              'Please check your internet connection and try again.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodySmallRegular(
                                color: textColor.withValues(alpha: 0.65),
                              ),
                            ),
                            AppGaps.h16,
                            FilledButton.icon(
                              onPressed: () =>
                                  context.read<ServicesCubit>().load(),
                              style: FilledButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Try Again'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (_isSearching &&
                    _isSearchingRemote &&
                    _searchItems.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_isSearching &&
                    _searchError != null &&
                    _searchItems.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.custom24,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 40,
                              color: textColor.withValues(alpha: 0.4),
                            ),
                            AppGaps.h8,
                            Text(
                              'Could not search services',
                              style: AppTextStyles.bodyMediumBold(
                                color: textColor,
                              ),
                            ),
                            AppGaps.h8,
                            TextButton.icon(
                              onPressed: () =>
                                  _runRemoteSearch(_searchQuery.trim()),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Try Again'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (displayed.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.custom24,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 44,
                              color: textColor.withValues(alpha: 0.35),
                            ),
                            AppGaps.h8,
                            Text(
                              _isSearching
                                  ? 'No services match "${_searchQuery.trim()}"'
                                  : 'No services available',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodyMediumMedium(
                                color: textColor.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else ...[
                  // ── Results count ─────────────────────────────────────────
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSpacing.custom16,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '$resultTotal service${resultTotal == 1 ? '' : 's'} found',
                              style: AppTextStyles.bodySmallMedium(
                                color: textColor.withOpacity(0.5),
                              ),
                            ),
                          ),
                          if (_isSearching && _isSearchingRemote)
                            SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: primary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(child: AppGaps.h10),

                  // ── Services Grid ─────────────────────────────────────────
                  SliverPadding(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.custom16,
                    ),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate((context, i) {
                        final cat = displayed[i];
                        return _AnimatedServiceCard(
                          category: cat,
                          index: i,
                          animController: _animController,
                          onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.categoryArtisans,
                            arguments: cat,
                          ),
                        );
                      }, childCount: displayed.length),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 14,
                            crossAxisSpacing: 14,
                            mainAxisExtent: 214,
                          ),
                    ),
                  ),

                  // ── Pagination Footer ─────────────────────────────────────
                  if (isLoadingMore || loadMoreError != null || hasNextPage)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                        child: Center(
                          child: isLoadingMore
                              ? SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: primary,
                                  ),
                                )
                              : loadMoreError != null
                              ? Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Could not load more services',
                                      style: AppTextStyles.bodySmallRegular(
                                        color: textColor.withValues(
                                          alpha: 0.65,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextButton.icon(
                                      onPressed: _isSearching
                                          ? _loadMoreSearch
                                          : () => context
                                                .read<ServicesCubit>()
                                                .loadMore(),
                                      icon: const Icon(
                                        Icons.refresh_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('Retry'),
                                    ),
                                  ],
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
                                      color: primary.withValues(alpha: 0.35),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 10,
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
                    ),

                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: MediaQuery.of(context).padding.bottom + 40,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Header
// ─────────────────────────────────────────────────────────────────────────────

class _HeaderBackground extends StatelessWidget {
  final bool isDark;
  final Color primary;
  final Color textColor;
  final int totalCount;

  const _HeaderBackground({
    required this.isDark,
    required this.primary,
    required this.textColor,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [AppColors.darkBackground, primary.withOpacity(0.18)]
              : [primary.withOpacity(0.12), primary.withOpacity(0.03)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -30,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                color: primary.withOpacity(isDark ? 0.07 : 0.06),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: -20,
            bottom: 10,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: primary.withOpacity(isDark ? 0.05 : 0.04),
                shape: BoxShape.circle,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                left: AppSpacing.custom16,
                right: AppSpacing.custom16,
                top: AppSpacing.custom48,
                bottom: AppSpacing.custom16,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: primary.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.home_repair_service_rounded,
                          color: primary,
                          size: 22,
                        ),
                      ),
                      AppGaps.w8,
                      Expanded(
                        child: Text(
                          'All Services',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.h3Heading.copyWith(
                            color: textColor,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  AppGaps.h4,
                  Text(
                    totalCount > 0
                        ? '$totalCount categories • Find what you need'
                        : 'Find what you need',
                    style: AppTextStyles.bodyMediumRegular(
                      color: textColor.withOpacity(0.55),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CollapsedTitle extends StatelessWidget {
  final Color textColor;
  const _CollapsedTitle({required this.textColor});

  @override
  Widget build(BuildContext context) {
    return Text(
      'All Services',
      style: AppTextStyles.bodyLargeBold(color: textColor),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sticky Search Bar
// ─────────────────────────────────────────────────────────────────────────────

class _StickySearchBarDelegate extends SliverPersistentHeaderDelegate {
  final TextEditingController controller;
  final String searchQuery;
  final Color bgColor;
  final Color surfaceColor;
  final Color textColor;
  final Color primary;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _StickySearchBarDelegate({
    required this.controller,
    required this.searchQuery,
    required this.bgColor,
    required this.surfaceColor,
    required this.textColor,
    required this.primary,
    required this.onChanged,
    required this.onClear,
  });

  static const double _height = 72.0;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final isPinned = shrinkOffset > 0 || overlapsContent;
    return Container(
      height: _height,
      decoration: BoxDecoration(
        color: bgColor,
        boxShadow: isPinned
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: _SearchBar(
        controller: controller,
        searchQuery: searchQuery,
        surfaceColor: surfaceColor,
        textColor: textColor,
        primary: primary,
        onChanged: onChanged,
        onClear: onClear,
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _StickySearchBarDelegate oldDelegate) {
    return oldDelegate.searchQuery != searchQuery ||
        oldDelegate.bgColor != bgColor ||
        oldDelegate.surfaceColor != surfaceColor ||
        oldDelegate.textColor != textColor ||
        oldDelegate.primary != primary ||
        oldDelegate.controller != controller;
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String searchQuery;
  final Color surfaceColor;
  final Color textColor;
  final Color primary;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SearchBar({
    required this.controller,
    required this.searchQuery,
    required this.surfaceColor,
    required this.textColor,
    required this.primary,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.custom16,
        vertical: AppSpacing.custom10,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(AppSpacing.custom16),
          border: Border.all(
            color: searchQuery.isNotEmpty
                ? primary.withValues(alpha: 0.5)
                : Colors.transparent,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          style: AppTextStyles.bodyMediumRegular(color: textColor),
          decoration: InputDecoration(
            hintText: 'Search services...',
            hintStyle: AppTextStyles.bodyMediumRegular(
              color: textColor.withValues(alpha: 0.38),
            ),
            prefixIcon: Icon(Icons.search_rounded, color: primary, size: 22),
            suffixIcon: searchQuery.isNotEmpty
                ? GestureDetector(
                    onTap: onClear,
                    child: Icon(
                      Icons.cancel_rounded,
                      color: textColor.withValues(alpha: 0.4),
                      size: 20,
                    ),
                  )
                : null,
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(
              horizontal: AppSpacing.custom16,
              vertical: AppSpacing.custom14,
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Animated Service Card
// ─────────────────────────────────────────────────────────────────────────────

class _AnimatedServiceCard extends StatelessWidget {
  final ServiceCategoryModel category;
  final int index;
  final AnimationController animController;
  final VoidCallback onTap;

  const _AnimatedServiceCard({
    required this.category,
    required this.index,
    required this.animController,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final delay = (index * 0.06).clamp(0.0, 0.7);
    final animation = CurvedAnimation(
      parent: animController,
      curve: Interval(
        delay,
        (delay + 0.4).clamp(0.0, 1.0),
        curve: Curves.easeOutBack,
      ),
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, 30 * (1 - animation.value)),
        child: Opacity(opacity: animation.value.clamp(0.0, 1.0), child: child),
      ),
      child: _ServiceCard(category: category, onTap: onTap),
    );
  }
}

class _ServiceCard extends StatefulWidget {
  final ServiceCategoryModel category;
  final VoidCallback onTap;

  const _ServiceCard({required this.category, required this.onTap});

  @override
  State<_ServiceCard> createState() => _ServiceCardState();
}

class _ServiceCardState extends State<_ServiceCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final cat = widget.category;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: Hero(
        tag: 'service_card_${cat.id}',
        flightShuttleBuilder: (_, animation, __, ___, ____) {
          return AnimatedBuilder(
            animation: animation,
            builder: (_, __) => _ServiceCardContent(cat: cat),
          );
        },
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 120),
          child: _ServiceCardContent(cat: cat),
        ),
      ),
    );
  }
}

class _ServiceCardContent extends StatelessWidget {
  final ServiceCategoryModel cat;

  const _ServiceCardContent({required this.cat});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.custom20),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.07) : AppColors.grey200,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.22 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon bubble
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(AppSpacing.custom12),
              ),
              child: Center(
                child: _CardIcon(iconSvg: cat.iconSvg, categoryName: cat.name),
              ),
            ),
            const SizedBox(height: 12),
            // Service name
            Text(
              cat.name,
              style: AppTextStyles.bodyMediumBold(color: textColor).copyWith(
                height: 1.2,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            if (cat.description != null && cat.description!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Flexible(
                child: Text(
                  cat.description!,
                  style: AppTextStyles.bodySmallRegular(
                    color: textColor.withValues(alpha: 0.58),
                  ).copyWith(height: 1.25),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            if ((cat.artisanCount ?? 0) >= 10) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.people_outline_rounded, size: 12, color: primary),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      '${cat.artisanCount} pros available',
                      style: AppTextStyles.bodySmallMedium(color: primary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Renders an inline SVG string; falls back to a category-appropriate icon.
class _CardIcon extends StatelessWidget {
  final String? iconSvg;
  final String categoryName;
  const _CardIcon({this.iconSvg, required this.categoryName});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    if (iconSvg != null && iconSvg!.isNotEmpty) {
      return SizedBox(
        width: 26,
        height: 26,
        child: SvgPicture.string(
          iconSvg!,
          fit: BoxFit.contain,
          colorFilter: ColorFilter.mode(primary, BlendMode.srcIn),
        ),
      );
    }
    return Icon(
      NetworkSvgIcon.iconForCategory(categoryName),
      color: primary,
      size: 24,
    );
  }
}
