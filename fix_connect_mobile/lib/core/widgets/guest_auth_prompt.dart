import 'package:fix_connect_mobile/app/router/app_navigator.dart';
import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:fix_connect_mobile/core/widgets/button_primary.dart';
import 'package:fix_connect_mobile/core/widgets/sheet_handle.dart';
import 'package:flutter/material.dart';

/// Full-screen prompt shown inside protected tabs when browsing as a guest.
class GuestPromptView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const GuestPromptView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final primary = context.primary;
    final textColor = context.textColor;

    return SafeArea(
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.custom24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 40, color: primary),
              ),
              AppGaps.h16,
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.header4Bold(color: textColor),
              ),
              AppGaps.h8,
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMediumRegular(
                  color: textColor.withValues(alpha: 0.65),
                ),
              ),
              AppGaps.h24,
              ButtonPrimary(
                text: 'Sign In',
                bgColor: primary,
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.login),
              ),
              AppGaps.h10,
              TextButton(
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.signup),
                child: Text(
                  'Create Free Account',
                  style: AppTextStyles.bodyMediumSemibold(color: primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet shown when a guest taps a protected action (e.g. Book Now).
Future<void> showGuestAuthSheet(
  BuildContext context, {
  required String title,
  required String message,
  String? pendingRoute,
  Object? pendingArguments,
}) {
  final primary = context.primary;
  final textColor = context.textColor;
  final bgColor = context.bgColor;
  final navigator = Navigator.of(context);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: bgColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        14,
        24,
        MediaQuery.of(ctx).padding.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetHandle(),
          AppGaps.h16,
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.person_outline_rounded, size: 30, color: primary),
          ),
          AppGaps.h16,
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.header4Bold(color: textColor),
          ),
          AppGaps.h8,
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMediumRegular(
              color: textColor.withValues(alpha: 0.65),
            ),
          ),
          AppGaps.h24,
          ButtonPrimary(
            text: 'Sign In',
            bgColor: primary,
            onTap: () {
              if (pendingRoute != null) {
                AppNavigator.setPendingRoute(pendingRoute, pendingArguments);
              }
              Navigator.pop(ctx);
              navigator.pushNamed(AppRoutes.login);
            },
          ),
          AppGaps.h10,
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () {
                if (pendingRoute != null) {
                  AppNavigator.setPendingRoute(pendingRoute, pendingArguments);
                }
                Navigator.pop(ctx);
                navigator.pushNamed(AppRoutes.signup);
              },
              child: Text(
                'Create Free Account',
                style: AppTextStyles.bodyMediumSemibold(color: primary),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
