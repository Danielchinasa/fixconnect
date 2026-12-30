import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/widgets/network_svg_icon.dart';
import 'package:fix_connect_mobile/features/home/data/models/service_category_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Hero header for ServiceDetailPage — uses the app's primary colour.
class ServiceHeroHeader extends StatelessWidget {
  final ServiceCategoryModel service;
  const ServiceHeroHeader({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    // Single-hue depth: slightly darkened at top, pure primary at bottom.
    final heroTop = Color.lerp(primary, Colors.black, 0.28)!;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [heroTop, primary],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -40,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.05),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: -30,
            bottom: 20,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.04),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.custom24,
                MediaQuery.paddingOf(context).top + 52,
                AppSpacing.custom24,
                AppSpacing.custom20,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                        width: 1.5,
                      ),
                    ),
                    child: _ServiceIcon(
                      iconSvg: service.iconSvg,
                      serviceName: service.name,
                    ),
                  ),
                  AppGaps.h10,
                  Flexible(
                    child: Text(
                      service.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        height: 1.12,
                        letterSpacing: -0.5,
                        fontFamily: 'Inter',
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  AppGaps.h8,
                  const Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ServiceHeroBadge(
                        icon: Icons.verified_rounded,
                        label: 'Verified Pros',
                      ),
                      ServiceHeroBadge(
                        icon: Icons.timer_outlined,
                        label: 'Fast Response',
                      ),
                      ServiceHeroBadge(
                        icon: Icons.shield_outlined,
                        label: 'Safe Payment',
                      ),
                    ],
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

/// Small pill badge used in [ServiceHeroHeader].
class ServiceHeroBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  const ServiceHeroBadge({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 11),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.bodySmallMedium(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

/// Renders an inline SVG string; falls back to a category-appropriate icon.
class _ServiceIcon extends StatelessWidget {
  final String? iconSvg;
  final String serviceName;
  const _ServiceIcon({this.iconSvg, required this.serviceName});

  @override
  Widget build(BuildContext context) {
    if (iconSvg != null && iconSvg!.isNotEmpty) {
      return Center(
        child: SizedBox(
          width: 36,
          height: 36,
          child: SvgPicture.string(
            iconSvg!,
            fit: BoxFit.contain,
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
          ),
        ),
      );
    }
    return Icon(
      NetworkSvgIcon.iconForCategory(serviceName),
      color: Colors.white,
      size: 36,
    );
  }
}

/// Transparent back button shown in the hero app bar.
class ServiceBackButton extends StatelessWidget {
  const ServiceBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Container(
        margin: EdgeInsets.all(AppSpacing.custom8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(AppSpacing.custom12),
          border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
        ),
        child: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: Colors.white,
          size: 18,
        ),
      ),
    );
  }
}
