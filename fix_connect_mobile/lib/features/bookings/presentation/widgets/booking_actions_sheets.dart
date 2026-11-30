import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:fix_connect_mobile/core/widgets/button_primary.dart';
import 'package:fix_connect_mobile/core/widgets/sheet_handle.dart';
import 'package:fix_connect_mobile/features/bookings/data/datasources/booking_remote_datasource.dart';
import 'package:fix_connect_mobile/features/bookings/data/models/booking_model.dart';
import 'package:flutter/material.dart';

/// Opens a simple bottom sheet to cancel a booking. Returns `true` on success.
Future<bool> showCancelBookingSheet(
  BuildContext context,
  BookingModel booking,
) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.bgColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _BookingReasonSheet(
      title: 'Cancel Booking?',
      subtitle:
          'Cancel your ${booking.service} request with ${booking.artisanName}.',
      reasons: const [
        'I no longer need the work',
        'Worker took too long to reply',
        'Booked the wrong date or time',
      ],
      confirmLabel: 'Yes, Cancel Booking',
      confirmColor: AppColors.error,
      onSubmit: (reason) => sl<BookingRemoteDataSource>().cancelBooking(
        bookingId: booking.id,
        reason: reason,
      ),
      successMessage: 'Booking cancelled.',
    ),
  );
  return result == true;
}

/// Opens a simple bottom sheet to report a worker / raise an issue.
/// Returns `true` on success.
Future<bool> showReportArtisanSheet(
  BuildContext context,
  BookingModel booking,
) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.bgColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _BookingReasonSheet(
      title: 'Report Worker',
      subtitle: 'Tell us what went wrong with ${booking.artisanName}.',
      reasons: const [
        'Worker did not show up',
        'Job was not done properly',
        'Asked for extra payment outside the app',
        'Unprofessional behaviour',
      ],
      confirmLabel: 'Submit Report',
      confirmColor: AppColors.error,
      onSubmit: (reason) => sl<BookingRemoteDataSource>().raiseDispute(
        bookingId: booking.id,
        reason: reason,
      ),
      successMessage: 'Report submitted. Our team will look into it.',
    ),
  );
  return result == true;
}

class _BookingReasonSheet extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<String> reasons;
  final String confirmLabel;
  final Color confirmColor;
  final Future<void> Function(String? reason) onSubmit;
  final String successMessage;

  const _BookingReasonSheet({
    required this.title,
    required this.subtitle,
    required this.reasons,
    required this.confirmLabel,
    required this.confirmColor,
    required this.onSubmit,
    required this.successMessage,
  });

  @override
  State<_BookingReasonSheet> createState() => _BookingReasonSheetState();
}

class _BookingReasonSheetState extends State<_BookingReasonSheet> {
  final _noteCtrl = TextEditingController();
  String? _selectedReason;
  bool _submitting = false;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    final note = _noteCtrl.text.trim();
    final combined = [
      if (_selectedReason != null) _selectedReason!,
      if (note.isNotEmpty) note,
    ].join(' — ');

    try {
      await widget.onSubmit(combined.isEmpty ? null : combined);
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.successMessage,
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.cyprus,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textColor = context.textColor;
    final surfaceColor = context.surfaceColor;
    final primary = context.primary;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        14,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: SheetHandle()),
            AppGaps.h16,
            Text(
              widget.title,
              style: AppTextStyles.header4Bold(color: textColor),
            ),
            AppGaps.h4,
            Text(
              widget.subtitle,
              style: AppTextStyles.bodySmallRegular(
                color: textColor.withValues(alpha: 0.65),
              ),
            ),
            AppGaps.h16,
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.reasons.map((r) {
                final selected = _selectedReason == r;
                return GestureDetector(
                  onTap: () => setState(
                    () => _selectedReason = selected ? null : r,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? primary : surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? primary
                            : textColor.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Text(
                      r,
                      style: AppTextStyles.bodySmallMedium(
                        color: selected ? Colors.white : textColor,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            AppGaps.h16,
            TextField(
              controller: _noteCtrl,
              maxLines: 2,
              style: AppTextStyles.bodyMediumRegular(color: textColor),
              decoration: InputDecoration(
                hintText: 'Add a short note (optional)',
                hintStyle: AppTextStyles.bodySmallRegular(
                  color: textColor.withValues(alpha: 0.4),
                ),
                filled: true,
                fillColor: surfaceColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            AppGaps.h24,
            ButtonPrimary(
              text: widget.confirmLabel,
              bgColor: widget.confirmColor,
              textColor: Colors.white,
              isLoading: _submitting,
              enabled: !_submitting,
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
