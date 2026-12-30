import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/widgets/network_svg_icon.dart';
import 'package:fix_connect_mobile/features/home/data/models/service_category_model.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/services_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ServiceCategoryGrid extends StatelessWidget {
  final Color primary;
  final Color textColor;
  final Color surfaceColor;
  final bool isDark;

  const ServiceCategoryGrid({
    super.key,
    required this.primary,
    required this.textColor,
    required this.surfaceColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ServicesCubit, ServicesCubitState>(
      builder: (context, state) {
        if (state is ServicesLoading || state is ServicesInitial) {
          return _LoadingGrid(primary: primary);
        }
        if (state is ServicesError) {
          return _ErrorView(
            message: state.message,
            primary: primary,
            textColor: textColor,
            onRetry: () => context.read<ServicesCubit>().load(),
          );
        }
        if (state is ServicesLoaded) {
          // Show 6 clear categories (2 rows of 3) on home; rest via "See all".
          final displayed = state.categories.take(6).toList();
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.custom16),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: AppSpacing.custom12,
                crossAxisSpacing: AppSpacing.custom12,
                mainAxisExtent: 124,
              ),
              itemCount: displayed.length,
              itemBuilder: (context, index) {
                final cat = displayed[index];
                return _CategoryItem(
                  category: cat,
                  primary: primary,
                  textColor: textColor,
                  surfaceColor: surfaceColor,
                  isDark: isDark,
                  onTap: () => Navigator.of(
                    context,
                  ).pushNamed(AppRoutes.serviceDetail, arguments: cat),
                );
              },
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

// ── Loading shimmer placeholder ───────────────────────────────────────────────

class _LoadingGrid extends StatelessWidget {
  final Color primary;
  const _LoadingGrid({required this.primary});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.custom16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: AppSpacing.custom12,
          crossAxisSpacing: AppSpacing.custom12,
          mainAxisExtent: 124,
        ),
        itemCount: 6,
        itemBuilder: (_, __) => Container(
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppSpacing.custom18),
          ),
        ),
      ),
    );
  }
}

// ── Error view with retry ─────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String message;
  final Color primary;
  final Color textColor;
  final VoidCallback onRetry;

  const _ErrorView({
    required this.message,
    required this.primary,
    required this.textColor,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.custom16),
      child: Column(
        children: [
          Text(
            'Could not load categories',
            style: AppTextStyles.bodySmallMedium(
              color: textColor.withValues(alpha: 0.6),
            ),
          ),
          AppGaps.h8,
          GestureDetector(
            onTap: onRetry,
            child: Text(
              'Retry',
              style: AppTextStyles.bodySmallSemibold(color: primary),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Category item with tap animation ─────────────────────────────────────────

class _CategoryItem extends StatefulWidget {
  final ServiceCategoryModel category;
  final Color primary;
  final Color textColor;
  final Color surfaceColor;
  final bool isDark;
  final VoidCallback onTap;

  const _CategoryItem({
    required this.category,
    required this.primary,
    required this.textColor,
    required this.surfaceColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_CategoryItem> createState() => _CategoryItemState();
}

class _CategoryItemState extends State<_CategoryItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: _CategoryTile(
          cat: widget.category,
          primary: widget.primary,
          textColor: widget.textColor,
          surfaceColor: widget.surfaceColor,
          isDark: widget.isDark,
        ),
      ),
    );
  }
}

// ── Tile: prominent icon badge + readable label ──────────────────────────────

class _CategoryTile extends StatelessWidget {
  final ServiceCategoryModel cat;
  final Color primary;
  final Color textColor;
  final Color surfaceColor;
  final bool isDark;

  const _CategoryTile({
    required this.cat,
    required this.primary,
    required this.textColor,
    required this.surfaceColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = isDark ? AppColors.sand : primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : primary.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.max,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.sand.withValues(alpha: 0.12)
                  : primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Center(
              child: _CategoryIcon(
                iconSvg: cat.iconSvg,
                categoryName: cat.name,
                color: iconColor,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Flexible(
            child: Text(
              cat.name,
              style: AppTextStyles.bodySmallSemibold(color: textColor).copyWith(
                height: 1.2,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Renders the category icon from an inline SVG string; falls back to a
/// category-appropriate Material icon derived from the category name.
class _CategoryIcon extends StatelessWidget {
  final String? iconSvg;
  final String categoryName;
  final Color color;

  const _CategoryIcon({
    this.iconSvg,
    required this.categoryName,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    if (iconSvg != null && iconSvg!.isNotEmpty) {
      return SizedBox(
        width: 30,
        height: 30,
        child: SvgPicture.string(
          iconSvg!,
          fit: BoxFit.contain,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        ),
      );
    }
    return Icon(
      NetworkSvgIcon.iconForCategory(categoryName),
      color: color,
      size: 30,
    );
  }
}
