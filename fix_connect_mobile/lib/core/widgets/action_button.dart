import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Visual hierarchy variants for standardized interactive buttons.
enum ActionButtonVariant {
  /// High-emphasis solid primary CTA (e.g. "Accept & Pay", "Send Quote").
  primary,

  /// Medium-emphasis outlined action (e.g. "Upload Receipt", "Leave a Review").
  secondary,

  /// Low-emphasis semantic destructive action (e.g. "Cancel Booking", "Report Issue").
  destructive,

  /// High-emphasis destructive confirmation (e.g. "Confirm Cancellation").
  destructiveFilled,
}

/// Industry-standard, responsive, tactile action button with ripple feedback,
/// consistent 52px tap target, loading spinner, and overflow-safe label layout.
class ActionButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final ActionButtonVariant variant;
  final VoidCallback? onPressed;
  final Color? colorOverride;
  final bool isLoading;
  final bool compact;

  const ActionButton({
    super.key,
    required this.label,
    this.icon,
    this.variant = ActionButtonVariant.primary,
    this.onPressed,
    this.colorOverride,
    this.isLoading = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final primary = colorOverride ?? Theme.of(context).colorScheme.primary;
    final minHeight = compact ? 44.0 : 52.0;
    final radius = BorderRadius.circular(14);
    final effectiveOnPressed = isLoading ? null : onPressed;

    switch (variant) {
      case ActionButtonVariant.primary:
      case ActionButtonVariant.destructiveFilled:
        final bg = variant == ActionButtonVariant.destructiveFilled
            ? AppColors.error
            : primary;
        return SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: effectiveOnPressed,
            style: FilledButton.styleFrom(
              backgroundColor: bg,
              foregroundColor: Colors.white,
              disabledBackgroundColor: bg.withValues(alpha: 0.45),
              disabledForegroundColor: Colors.white.withValues(alpha: 0.85),
              minimumSize: Size(double.infinity, minHeight),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: radius),
              elevation: 0,
            ),
            child: _ButtonContent(
              label: label,
              icon: icon,
              color: Colors.white,
              isLoading: isLoading,
            ),
          ),
        );

      case ActionButtonVariant.secondary:
      case ActionButtonVariant.destructive:
        final fg = variant == ActionButtonVariant.destructive
            ? AppColors.error
            : primary;
        return SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: effectiveOnPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: fg,
              backgroundColor: fg.withValues(alpha: 0.06),
              side: BorderSide(color: fg.withValues(alpha: 0.35), width: 1.2),
              minimumSize: Size(double.infinity, minHeight),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: radius),
            ),
            child: _ButtonContent(
              label: label,
              icon: icon,
              color: fg,
              isLoading: isLoading,
            ),
          ),
        );
    }
  }
}

class _ButtonContent extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color color;
  final bool isLoading;

  const _ButtonContent({
    required this.label,
    required this.icon,
    required this.color,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMediumBold(color: color),
          ),
        ),
      ],
    );
  }
}
