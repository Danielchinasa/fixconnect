import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/artisan_card.dart';
import 'package:flutter/material.dart';

/// Horizontal scroll of top workers for a service category,
/// reusing the same [ArtisanCard] design as the Home dashboard.
class ServiceFeaturedArtisans extends StatelessWidget {
  final List<ArtisanModel> artisans;
  final String? serviceLabel;
  const ServiceFeaturedArtisans({
    super.key,
    required this.artisans,
    this.serviceLabel,
  });

  @override
  Widget build(BuildContext context) {
    if (artisans.isEmpty) return const SizedBox.shrink();

    final textColor = context.textColor;
    final surfaceColor = context.surfaceColor;
    final primary = context.primary;
    final isDark = context.isDark;
    final accent = isDark ? AppColors.sand : primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.custom16),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              AppGaps.w8,
              Text(
                'Trusted Workers',
                style: AppTextStyles.bodyLargeBold(color: textColor),
              ),
              const Spacer(),
              if (serviceLabel != null)
                GestureDetector(
                  onTap: () => Navigator.of(
                    context,
                  ).pushNamed(AppRoutes.searchResults, arguments: serviceLabel),
                  child: Text(
                    'See All',
                    style: AppTextStyles.bodySmallMedium(color: accent),
                  ),
                ),
            ],
          ),
        ),
        AppGaps.h10,
        SizedBox(
          height: 176,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.custom16),
            separatorBuilder: (_, __) => AppGaps.w16,
            itemCount: artisans.length,
            itemBuilder: (_, i) => ArtisanCard(
              artisan: artisans[i],
              surfaceColor: surfaceColor,
              textColor: textColor,
              primary: primary,
              isDark: isDark,
              onTap: () => Navigator.of(
                context,
              ).pushNamed(AppRoutes.artisanProfile, arguments: artisans[i]),
            ),
          ),
        ),
        AppGaps.h24,
      ],
    );
  }
}
