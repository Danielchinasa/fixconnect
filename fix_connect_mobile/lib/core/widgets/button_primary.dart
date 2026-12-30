import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:flutter/material.dart';

class ButtonPrimary extends StatelessWidget {
  const ButtonPrimary({
    super.key,
    required this.text,
    this.onTap,
    this.leadingIcon,
    this.trailing,
    required this.bgColor,
    this.textColor,
    this.enabled = true,
    this.isLoading = false,
  });

  final String text;
  final VoidCallback? onTap;
  final IconData? leadingIcon;
  final Widget? trailing;
  final bool enabled;
  final Color bgColor;
  final Color? textColor;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final primary = colorScheme.primary;
    final isInverse = bgColor != primary && bgColor != AppColors.success && bgColor != AppColors.error;
    final resolvedTextColor =
        textColor ?? (isInverse ? colorScheme.onSurface : Colors.white);

    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: (enabled && !isLoading) ? onTap : null,
        style: FilledButton.styleFrom(
          backgroundColor: bgColor,
          foregroundColor: resolvedTextColor,
          disabledBackgroundColor: AppColors.grey400,
          disabledForegroundColor: Colors.white.withValues(alpha: 0.85),
          minimumSize: const Size(double.infinity, 52),
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.custom16,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: isLoading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  valueColor: AlwaysStoppedAnimation<Color>(resolvedTextColor),
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (leadingIcon != null) ...[
                    Icon(leadingIcon, size: 19, color: resolvedTextColor),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      text,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyLargeBold(
                        color: resolvedTextColor,
                      ),
                    ),
                  ),
                  if (trailing != null)
                    Padding(
                      padding: EdgeInsets.only(
                        right: AppSpacing.custom4,
                        left: AppSpacing.custom10,
                      ),
                      child: trailing,
                    ),
                ],
              ),
      ),
    );
  }
}
