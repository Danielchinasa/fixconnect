import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/features/bookings/data/models/booking_model.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/widgets/countdown_badge.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class BookingCard extends StatelessWidget {
  final BookingModel booking;
  final Color textColor;
  final Color surfaceColor;
  final bool isDark;
  final VoidCallback? onTap;
  final VoidCallback? onCancel;
  final VoidCallback? onReport;

  const BookingCard({
    super.key,
    required this.booking,
    required this.textColor,
    required this.surfaceColor,
    required this.isDark,
    this.onTap,
    this.onCancel,
    this.onReport,
  });

  bool get _canCancel => booking.canCustomerCancelFree;

  bool get _canReport => booking.canCustomerReport;

  @override
  Widget build(BuildContext context) {
    final status = booking.status;
    final statusColor = status.color;
    final primary = Theme.of(context).colorScheme.primary;
    final accent = isDark ? AppColors.sand : primary;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.symmetric(
          horizontal: AppSpacing.custom16,
          vertical: AppSpacing.custom6,
        ),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(AppSpacing.custom18),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : primary.withValues(alpha: 0.08),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.custom16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: artisan info + service + status badge
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: accent.withValues(alpha: 0.14),
                    child: Text(
                      booking.artisanInitials,
                      style: AppTextStyles.bodySmallBold(color: accent),
                    ),
                  ),
                  SizedBox(width: AppSpacing.custom10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          booking.artisanName,
                          style: AppTextStyles.bodyMediumBold(color: textColor),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          booking.service,
                          style: AppTextStyles.bodySmallRegular(
                            color: textColor.withValues(alpha: 0.6),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StatusBadge(status: status, statusColor: statusColor),
                ],
              ),

              SizedBox(height: AppSpacing.custom12),
              Divider(height: 1, color: textColor.withValues(alpha: 0.08)),
              SizedBox(height: AppSpacing.custom12),

              // Middle row: date/time + price
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DetailRow(
                          icon: Icons.calendar_today_rounded,
                          label:
                              '${DateFormat('EEE, d MMM').format(booking.scheduledDate)} · ${booking.timeSlot}',
                          textColor: textColor,
                          iconColor: textColor.withValues(alpha: 0.5),
                        ),
                        if (booking.address.isNotEmpty) ...[
                          SizedBox(height: AppSpacing.custom4),
                          _DetailRow(
                            icon: Icons.location_on_outlined,
                            label: booking.address,
                            textColor: textColor,
                            iconColor: textColor.withValues(alpha: 0.5),
                          ),
                        ],
                        if (!status.isTerminal &&
                            booking.artisanPhone != null &&
                            booking.artisanPhone!.isNotEmpty) ...[
                          SizedBox(height: AppSpacing.custom4),
                          _DetailRow(
                            icon: Icons.phone_outlined,
                            label: booking.artisanPhone!,
                            textColor: textColor,
                            iconColor: textColor.withValues(alpha: 0.5),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        status == BookingStatus.pending
                            ? 'Pending'
                            : booking.totalPrice,
                        style: AppTextStyles.bodyLargeBold(
                          color: status == BookingStatus.pending
                              ? textColor.withValues(alpha: 0.5)
                              : accent,
                        ),
                      ),
                      Text(
                        status == BookingStatus.pending ? 'Price' : 'Total',
                        style: AppTextStyles.bodySmallRegular(
                          color: textColor.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              if (booking.hasMaterialDeposit &&
                  status != BookingStatus.pending &&
                  status != BookingStatus.cancelled &&
                  status != BookingStatus.declined) ...[
                SizedBox(height: AppSpacing.custom10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cyprus.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        booking.materialProofUrls.isNotEmpty
                            ? Icons.receipt_long_rounded
                            : Icons.verified_user_rounded,
                        size: 13,
                        color: accent,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          booking.materialProofUrls.isNotEmpty
                              ? 'Receipt Uploaded · ${booking.formattedDeposit} advance insured'
                              : 'Materials Advance: ${booking.formattedDeposit} · Insured',
                          style: AppTextStyles.bodySmallSemibold(
                            color: accent,
                          ).copyWith(fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (booking.responseDeadline != null) ...[
                SizedBox(height: AppSpacing.custom10),
                BookingCountdownBadge(
                  deadline: booking.responseDeadline!,
                  compact: true,
                  prefix: status == BookingStatus.pending
                      ? 'Awaiting quote ·'
                      : 'Respond within',
                ),
              ],

              // Action row: Cancel / Report / View
              if (_canCancel || _canReport) ...[
                SizedBox(height: AppSpacing.custom12),
                Divider(height: 1, color: textColor.withValues(alpha: 0.08)),
                SizedBox(height: AppSpacing.custom10),
                Row(
                  children: [
                    if (_canCancel && onCancel != null)
                      _ActionPill(
                        label: 'Cancel',
                        icon: Icons.close_rounded,
                        color: AppColors.error,
                        onTap: onCancel!,
                      ),
                    if (_canReport && onReport != null)
                      _ActionPill(
                        label: 'Report Issue',
                        icon: Icons.flag_outlined,
                        color: AppColors.error,
                        onTap: onReport!,
                      ),
                    const Spacer(),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          status == BookingStatus.quoteSent
                              ? 'Review & Pay'
                              : status == BookingStatus.confirmed
                              ? 'Proceed to Pay'
                              : status == BookingStatus.pendingConfirmation
                              ? 'Approve Work'
                              : 'View Details',
                          style: AppTextStyles.bodySmallBold(color: accent),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 12,
                          color: accent,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionPill({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(label, style: AppTextStyles.bodySmallSemibold(color: color)),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final BookingStatus status;
  final Color statusColor;

  const _StatusBadge({required this.status, required this.statusColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: 12, color: statusColor),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: AppTextStyles.bodySmallSemibold(color: statusColor),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color textColor;
  final Color iconColor;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.textColor,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: iconColor),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.bodySmallRegular(
              color: textColor.withValues(alpha: 0.7),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
