import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:fix_connect_mobile/core/widgets/city_area_picker_sheet.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/home/utils/artisan_location_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AllArtisansPage extends StatefulWidget {
  final List<ArtisanModel> artisans;

  const AllArtisansPage({super.key, required this.artisans});

  @override
  State<AllArtisansPage> createState() => _AllArtisansPageState();
}

class _AllArtisansPageState extends State<AllArtisansPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedArea;
  bool _showAllLocations = false;

  Future<void> _pickAreaFilter() async {
    final currentCity = ArtisanLocationHelper.resolveCustomerCity(context);
    final picked = await showCityAreaPickerSheet(
      context,
      currentLocation: _selectedArea != null && currentCity != null
          ? '$_selectedArea, $currentCity'
          : _selectedArea,
      lockedCity: currentCity,
      allowOther: true,
      title: currentCity != null
          ? 'Filter by Area in $currentCity'
          : 'Filter by Area',
    );
    if (picked != null && mounted) {
      setState(() => _selectedArea = picked.area);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ArtisanModel> get _filtered {
    return widget.artisans.where((a) {
      final matchesArea = ArtisanLocationHelper.matchesAreaFilter(
        a,
        _selectedArea,
      );
      if (!matchesArea) return false;
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return a.name.toLowerCase().contains(q) ||
          a.specialty.toLowerCase().contains(q) ||
          a.location.toLowerCase().contains(q) ||
          a.categories.any((c) => c.name.toLowerCase().contains(q));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final textColor = context.textColor;
    final primary = context.primary;
    final surfaceColor = context.surfaceColor;
    final bgColor = isDark
        ? AppColors.darkBackground
        : AppColors.lightBackground;

    final customerLoc = _showAllLocations
        ? null
        : ArtisanLocationHelper.resolveCustomerLocation(context);
    final results = ArtisanLocationHelper.filterByLocation(
      _filtered,
      customerLoc,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: bgColor,
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── App bar ───────────────────────────────────────────────────
            SliverAppBar(
              pinned: true,
              backgroundColor: bgColor,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: textColor,
                  size: 20,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: Text(
                'Top-Rated Artisans',
                style: AppTextStyles.bodyLargeBold(color: textColor),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(60),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.custom16,
                    0,
                    AppSpacing.custom16,
                    AppSpacing.custom12,
                  ),
                  child: _SearchBar(
                    controller: _searchController,
                    surfaceColor: surfaceColor,
                    textColor: textColor,
                    primary: primary,
                    isDark: isDark,
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                ),
              ),
            ),

            // ── Count + Area filter ───────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.custom16,
                  AppSpacing.custom16,
                  AppSpacing.custom16,
                  AppSpacing.custom8,
                ),
                child: Row(
                  children: [
                    Text(
                      '${results.length} artisan${results.length == 1 ? '' : 's'}',
                      style: AppTextStyles.bodySmallRegular(
                        color: textColor.withValues(alpha: 0.55),
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: _selectedArea != null
                          ? () => setState(() => _selectedArea = null)
                          : _pickAreaFilter,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _selectedArea != null
                              ? primary.withValues(alpha: 0.12)
                              : surfaceColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _selectedArea != null
                                ? primary
                                : textColor.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 14,
                              color: _selectedArea != null
                                  ? primary
                                  : textColor.withValues(alpha: 0.55),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _selectedArea ?? 'Filter by area',
                              style: AppTextStyles.bodySmallSemibold(
                                color: _selectedArea != null
                                    ? primary
                                    : textColor,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              _selectedArea != null
                                  ? Icons.close_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              size: 14,
                              color: _selectedArea != null
                                  ? primary
                                  : textColor.withValues(alpha: 0.55),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── List ──────────────────────────────────────────────────────
            if (results.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        customerLoc != null
                            ? Icons.location_off_outlined
                            : Icons.search_off_rounded,
                        size: 48,
                        color: textColor.withOpacity(0.25),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        customerLoc != null && _searchQuery.isEmpty
                            ? 'No artisans in $customerLoc yet'
                            : 'No artisans found',
                        style: AppTextStyles.bodyMediumSemibold(
                          color: textColor.withOpacity(0.45),
                        ),
                      ),
                      if (customerLoc != null) ...[
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () =>
                              setState(() => _showAllLocations = true),
                          icon: const Icon(Icons.public_rounded, size: 18),
                          label: const Text('View All Locations'),
                        ),
                      ],
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.custom16),
                sliver: SliverList.separated(
                  itemCount: results.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final artisan = results[i];
                    return _ArtisanListTile(
                      artisan: artisan,
                      surfaceColor: surfaceColor,
                      textColor: textColor,
                      primary: primary,
                      isDark: isDark,
                      onTap: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.artisanProfile, arguments: artisan),
                    );
                  },
                ),
              ),

            SliverToBoxAdapter(
              child: SizedBox(
                height: MediaQuery.of(context).padding.bottom + 24,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Artisan list tile ─────────────────────────────────────────────────────────
class _ArtisanListTile extends StatelessWidget {
  final ArtisanModel artisan;
  final Color surfaceColor;
  final Color textColor;
  final Color primary;
  final bool isDark;
  final VoidCallback onTap;

  const _ArtisanListTile({
    required this.artisan,
    required this.surfaceColor,
    required this.textColor,
    required this.primary,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dividerColor = isDark
        ? Colors.white.withOpacity(0.07)
        : Colors.black.withOpacity(0.06);

    final categoryLabels = artisan.categories.isNotEmpty
        ? artisan.categories.map((c) => c.name).toList()
        : [if (artisan.specialty.isNotEmpty) artisan.specialty];

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: dividerColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.20 : 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // ── Avatar ────────────────────────────────────────────────────
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: artisan.badgeColor.withOpacity(0.12),
                    border: Border.all(
                      color: artisan.badgeColor.withOpacity(0.30),
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: artisan.avatarUrl != null
                        ? Image.network(
                            artisan.avatarUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Center(
                              child: Text(
                                artisan.initials,
                                style: AppTextStyles.bodyLargeBold(
                                  color: artisan.badgeColor,
                                ),
                              ),
                            ),
                          )
                        : Center(
                            child: Text(
                              artisan.initials,
                              style: AppTextStyles.bodyLargeBold(
                                color: artisan.badgeColor,
                              ),
                            ),
                          ),
                  ),
                ),
                // Online dot
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      color: artisan.isOnline
                          ? const Color(0xFF22C55E)
                          : const Color(0xFF9E9E9E),
                      shape: BoxShape.circle,
                      border: Border.all(color: surfaceColor, width: 2),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(width: 14),

            // ── Main info ─────────────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name + verified + featured
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          artisan.name,
                          style: AppTextStyles.bodyMediumBold(color: textColor),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (artisan.isVerified)
                        const Padding(
                          padding: EdgeInsets.only(left: 4),
                          child: Icon(
                            Icons.verified_rounded,
                            color: Color(0xFF22C55E),
                            size: 16,
                          ),
                        ),
                      if (artisan.isFeatured)
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFB800),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            '★ Top',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.black,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),

                  // Category chips
                  if (categoryLabels.isNotEmpty)
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: categoryLabels
                          .map(
                            (label) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                label,
                                style: AppTextStyles.bodySmallMedium(
                                  color: primary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  const SizedBox(height: 7),

                  // Location
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_rounded,
                        size: 13,
                        color: textColor.withOpacity(0.45),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          artisan.location,
                          style: AppTextStyles.bodySmallRegular(
                            color: textColor.withOpacity(0.55),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            // ── Right column: rating + price + arrow ──────────────────────
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Rating
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFB800).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: 13,
                        color: artisan.rating > 0
                            ? const Color(0xFFFFB800)
                            : textColor.withOpacity(0.35),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        artisan.rating > 0
                            ? artisan.rating.toStringAsFixed(1)
                            : 'New',
                        style: AppTextStyles.bodySmallBold(
                          color: artisan.rating > 0
                              ? const Color(0xFFFFB800)
                              : textColor.withOpacity(0.5),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),

                // Reviews count
                if (artisan.reviews > 0)
                  Text(
                    '${artisan.reviews} reviews',
                    style: AppTextStyles.bodySmallRegular(
                      color: textColor.withOpacity(0.45),
                    ),
                  ),

                const SizedBox(height: 6),

                // Quote expectation
                Text(
                  'Free quote',
                  style: AppTextStyles.bodySmallSemibold(
                    color: isDark ? Colors.white : primary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'View',
                    style: AppTextStyles.bodySmallBold(color: Colors.white),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Search bar ────────────────────────────────────────────────────────────────
class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final Color surfaceColor;
  final Color textColor;
  final Color primary;
  final bool isDark;
  final ValueChanged<String> onChanged;

  const _SearchBar({
    required this.controller,
    required this.surfaceColor,
    required this.textColor,
    required this.primary,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.08)
              : Colors.black.withOpacity(0.07),
        ),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: AppTextStyles.bodyMediumRegular(color: textColor),
        decoration: InputDecoration(
          hintText: 'Search by name, skill or location…',
          hintStyle: AppTextStyles.bodyMediumRegular(
            color: textColor.withOpacity(0.4),
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: textColor.withOpacity(0.45),
            size: 20,
          ),
          suffixIcon: controller.text.isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    controller.clear();
                    onChanged('');
                  },
                  child: Icon(
                    Icons.close_rounded,
                    color: textColor.withOpacity(0.45),
                    size: 18,
                  ),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
        ),
      ),
    );
  }
}
