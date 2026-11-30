import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/features/bookings/data/models/booking_model.dart';
import 'package:flutter/material.dart';

/// Highlights the single most urgent booking action on the Home dashboard.
/// Renders nothing when there is no actionable booking.
class ActionNeededBanner extends StatelessWidget {
  final List<BookingModel> bookings;
  final bool isArtisan;

  const ActionNeededBanner({
    super.key,
    required this.bookings,
    required this.isArtisan,
  });

  BookingModel? _pickActionable() {
    final priority = isArtisan
        ? const [BookingStatus.pending, BookingStatus.inProgress]
        : const [
            BookingStatus.pendingConfirmation,
            BookingStatus.quoteSent,
            BookingStatus.confirmed,
          ];

    for (final status in priority) {
      for (final b in bookings) {
        if (b.status == status) return b;
      }
    }
    return null;
  }

  ({String title, String subtitle, IconData icon}) _copyFor(BookingModel b) {
    if (isArtisan) {
      if (b.status == BookingStatus.pending) {
        final who = (b.customerName != null && b.customerName!.isNotEmpty)
            ? b.customerName!
            : 'A customer';
        return (
          title: 'New job request',
          subtitle: '$who needs ${b.service}. Tap to send price.',
          icon: Icons.work_outline_rounded,
        );
      }
      final who = (b.customerName != null && b.customerName!.isNotEmpty)
          ? b.customerName!
          : 'customer';
      return (
        title: 'Job in progress',
        subtitle: '${b.service} for $who. Tap when done.',
        icon: Icons.construction_rounded,
      );
    }

    switch (b.status) {
      case BookingStatus.pendingConfirmation:
        return (
          title: 'Confirm job is done',
          subtitle:
              '${b.artisanName} finished ${b.service}. Tap to confirm.',
          icon: Icons.task_alt_rounded,
        );
      case BookingStatus.quoteSent:
        return (
          title: 'Price ready: ${b.totalPrice}',
          subtitle:
              '${b.artisanName} sent a price for ${b.service}. Tap to pay.',
          icon: Icons.payments_rounded,
        );
      case BookingStatus.confirmed:
        return (
          title: 'Pay ${b.totalPrice} to start',
          subtitle: 'Tap to pay safely so ${b.artisanName} can begin.',
          icon: Icons.lock_outline_rounded,
        );
      default:
        return (
          title: 'Booking update',
          subtitle: 'Tap to view ${b.service}.',
          icon: Icons.info_outline_rounded,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = _pickActionable();
    if (booking == null) return const SizedBox.shrink();

    final copy = _copyFor(booking);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.custom16,
        AppSpacing.custom16,
        AppSpacing.custom16,
        0,
      ),
      child: Material(
        color: AppColors.cyprus,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(
            context,
          ).pushNamed(AppRoutes.bookingDetail, arguments: booking),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.sand.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(copy.icon, color: AppColors.sand, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        copy.title,
                        style: AppTextStyles.bodyMediumBold(
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        copy.subtitle,
                        style: AppTextStyles.bodySmallRegular(
                          color: AppColors.sand.withValues(alpha: 0.9),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppColors.sand.withValues(alpha: 0.8),
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
