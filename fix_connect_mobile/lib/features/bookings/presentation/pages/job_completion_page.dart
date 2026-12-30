import 'dart:io';

import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/core/errors/error_message.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:fix_connect_mobile/core/widgets/button_primary.dart';
import 'package:fix_connect_mobile/core/widgets/photo_options_sheet.dart';
import 'package:fix_connect_mobile/features/bookings/data/datasources/booking_remote_datasource.dart';
import 'package:fix_connect_mobile/features/bookings/data/models/booking_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

class JobCompletionPage extends StatefulWidget {
  final BookingModel booking;

  const JobCompletionPage({super.key, required this.booking});

  @override
  State<JobCompletionPage> createState() => _JobCompletionPageState();
}

class _JobCompletionPageState extends State<JobCompletionPage> {
  final _noteController = TextEditingController();
  final _photos = <File>[]; // max 3
  final _picker = ImagePicker();
  bool _isSubmitting = false;

  static const _maxPhotos = 3;

  BookingModel get booking => widget.booking;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  // ── Photo picking ─────────────────────────────────────────────────────────

  Future<void> _pickPhoto() async {
    final result = await showPhotoOptionsSheet(
      context,
      isDark: context.isDark,
      primary: context.primary,
      title: 'Add Proof Photo',
      showRemove: false,
    );
    if (result == null) return;

    final source = result == PhotoOptionResult.camera
        ? ImageSource.camera
        : ImageSource.gallery;

    final picked = await _picker.pickImage(source: source, imageQuality: 80);
    if (picked == null) return;

    setState(() => _photos.add(File(picked.path)));
  }

  void _removePhoto(int index) {
    setState(() => _photos.removeAt(index));
  }

  // ── Submit ────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    if (_photos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least 1 proof photo.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // Confirm
    final textColor = context.textColor;
    final bgColor = context.bgColor;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: bgColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Submit Completed Work?',
          style: AppTextStyles.header4Bold(color: textColor),
        ),
        content: Text(
          booking.hasMaterialDeposit
              ? 'This will notify the customer that the job is done. '
                    'Your remaining ${booking.formattedBalance} balance will be released after the customer confirms.'
              : 'This will notify the customer that the job is done. '
                    'The escrow funds will be released after the customer confirms.',
          style: AppTextStyles.bodyMediumRegular(
            color: textColor.withValues(alpha: 0.65),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: AppTextStyles.bodyMediumMedium(
                color: textColor.withValues(alpha: 0.5),
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Confirm & Submit',
              style: AppTextStyles.bodyMediumBold(color: context.primary),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      await sl<BookingRemoteDataSource>().markComplete(
        bookingId: booking.id,
        photoPaths: _photos.map((f) => f.path).toList(),
        note: _noteController.text,
      );
      if (!mounted) return;

      _showSuccessSheet();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorMessage.from(e)),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSuccessSheet() {
    final textColor = context.textColor;
    final primary = context.primary;
    final bgColor = context.bgColor;

    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.secondary,
                size: 32,
              ),
            ),
            AppGaps.h16,
            Text(
              'Job Marked Complete!',
              style: AppTextStyles.header4Bold(color: textColor),
            ),
            AppGaps.h8,
            Text(
              'The customer has been notified to review your work. '
              'Once they confirm, the escrow funds will be released to you.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMediumRegular(
                color: textColor.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 28),
            ButtonPrimary(
              text: 'Back to Orders',
              bgColor: primary,
              onTap: () {
                Navigator.pop(context); // dismiss sheet
                Navigator.pop(context); // back to detail
                Navigator.pop(context); // back to orders list
              },
            ),
          ],
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final textColor = context.textColor;
    final bgColor = context.bgColor;
    final surfaceColor = context.surfaceColor;
    final primary = context.primary;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          backgroundColor: bgColor,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_rounded,
              size: 20,
              color: textColor,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'Complete Job',
            style: AppTextStyles.header4Bold(color: textColor),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.custom24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Job summary ────────────────────────────────────────────
              _JobSummaryCard(
                booking: booking,
                textColor: textColor,
                surfaceColor: surfaceColor,
              ),
              AppGaps.h24,

              // ── Proof photos ───────────────────────────────────────────
              Text(
                'Proof of Work Photos',
                style: AppTextStyles.bodyLargeBold(color: textColor),
              ),
              const SizedBox(height: 4),
              Text(
                'Upload at least 1 photo (max $_maxPhotos) showing the completed work.',
                style: AppTextStyles.bodySmallRegular(
                  color: textColor.withValues(alpha: 0.55),
                ),
              ),
              AppGaps.h16,
              _PhotoGrid(
                photos: _photos,
                maxPhotos: _maxPhotos,
                primary: primary,
                textColor: textColor,
                surfaceColor: surfaceColor,
                onAdd: _pickPhoto,
                onRemove: _removePhoto,
              ),
              AppGaps.h24,

              // ── Completion note ────────────────────────────────────────
              Text(
                'Completion Note',
                style: AppTextStyles.bodyLargeBold(color: textColor),
              ),
              const SizedBox(height: 4),
              Text(
                'Optional — describe the work you did.',
                style: AppTextStyles.bodySmallRegular(
                  color: textColor.withValues(alpha: 0.55),
                ),
              ),
              AppGaps.h10,
              TextField(
                controller: _noteController,
                maxLines: 4,
                maxLength: 500,
                style: AppTextStyles.bodyMediumRegular(color: textColor),
                decoration: InputDecoration(
                  hintText: 'e.g. Replaced faulty pipe and tested for leaks...',
                  hintStyle: AppTextStyles.bodyMediumRegular(
                    color: textColor.withValues(alpha: 0.35),
                  ),
                  filled: true,
                  fillColor: surfaceColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
              AppGaps.h32,

              // ── Submit button ──────────────────────────────────────────
              ButtonPrimary(
                text: 'Submit Completed Work',
                leadingIcon: Icons.check_circle_rounded,
                bgColor: primary,
                isLoading: _isSubmitting,
                enabled: !_isSubmitting,
                onTap: _submit,
              ),
              AppGaps.h10,
              Center(
                child: Text(
                  'The customer will review before funds are released.',
                  style: AppTextStyles.bodySmallMedium(
                    color: textColor.withValues(alpha: 0.4),
                  ),
                ),
              ),
              SizedBox(height: MediaQuery.of(context).padding.bottom + 24),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Job Summary Card ──────────────────────────────────────────────────────────

class _JobSummaryCard extends StatelessWidget {
  final BookingModel booking;
  final Color textColor, surfaceColor;

  const _JobSummaryCard({
    required this.booking,
    required this.textColor,
    required this.surfaceColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppSpacing.custom16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.construction_rounded,
                color: BookingStatus.inProgress.color,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                booking.service,
                style: AppTextStyles.bodyMediumBold(color: textColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (booking.serviceDescription != null &&
              booking.serviceDescription!.isNotEmpty)
            Text(
              booking.serviceDescription!,
              style: AppTextStyles.bodySmallRegular(
                color: textColor.withValues(alpha: 0.6),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.person_outline_rounded,
                size: 16,
                color: textColor.withValues(alpha: 0.45),
              ),
              const SizedBox(width: 6),
              Text(
                booking.customerName ?? 'Customer',
                style: AppTextStyles.bodySmallMedium(
                  color: textColor.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(width: 16),
              Icon(
                Icons.attach_money_rounded,
                size: 16,
                color: textColor.withValues(alpha: 0.45),
              ),
              const SizedBox(width: 4),
              Text(
                booking.hasMaterialDeposit
                    ? '${booking.formattedBalance} balance remaining'
                    : booking.totalPrice,
                style: AppTextStyles.bodySmallBold(color: textColor),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Photo Grid ────────────────────────────────────────────────────────────────

class _PhotoGrid extends StatelessWidget {
  final List<File> photos;
  final int maxPhotos;
  final Color primary, textColor, surfaceColor;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  const _PhotoGrid({
    required this.photos,
    required this.maxPhotos,
    required this.primary,
    required this.textColor,
    required this.surfaceColor,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(maxPhotos, (i) {
        if (i < photos.length) {
          return _photoTile(i);
        } else if (i == photos.length) {
          return _addTile();
        }
        return _emptyTile();
      }),
    );
  }

  Widget _photoTile(int index) {
    return Expanded(
      child: Padding(
        padding: EdgeInsets.only(right: index < maxPhotos - 1 ? 10 : 0),
        child: AspectRatio(
          aspectRatio: 1,
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(photos[index], fit: BoxFit.cover),
                ),
              ),
              // Required badge on first photo
              if (index == 0)
                Positioned(
                  bottom: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Required',
                      style: AppTextStyles.bodySmallBold(
                        color: Colors.white,
                      ).copyWith(fontSize: 10),
                    ),
                  ),
                ),
              // Remove button
              Positioned(
                top: 4,
                right: 4,
                child: GestureDetector(
                  onTap: () => onRemove(index),
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _addTile() {
    return Expanded(
      child: Padding(
        padding: EdgeInsets.only(right: photos.length < maxPhotos - 1 ? 10 : 0),
        child: AspectRatio(
          aspectRatio: 1,
          child: GestureDetector(
            onTap: onAdd,
            child: Container(
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: primary.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo_rounded, color: primary, size: 28),
                  const SizedBox(height: 6),
                  Text(
                    photos.isEmpty ? 'Add Photo *' : 'Add Photo',
                    style: AppTextStyles.bodySmallMedium(color: primary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyTile() {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: 0),
        child: AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: textColor.withValues(alpha: 0.08)),
            ),
            child: Center(
              child: Icon(
                Icons.image_outlined,
                color: textColor.withValues(alpha: 0.15),
                size: 28,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
