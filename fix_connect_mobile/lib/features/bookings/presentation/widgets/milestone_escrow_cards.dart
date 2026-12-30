import 'dart:io';

import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/core/errors/error_message.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:fix_connect_mobile/core/widgets/button_primary.dart';
import 'package:fix_connect_mobile/core/widgets/confirm_sheet.dart';
import 'package:fix_connect_mobile/core/widgets/inline_error_banner.dart';
import 'package:fix_connect_mobile/core/widgets/photo_options_sheet.dart';
import 'package:fix_connect_mobile/core/widgets/sheet_handle.dart';
import 'package:fix_connect_mobile/features/bookings/data/datasources/booking_remote_datasource.dart';
import 'package:fix_connect_mobile/features/bookings/data/models/booking_model.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

// ── 1. Itemized Price & Escrow Milestone Breakdown Card ───────────────────────

class PriceBreakdownCard extends StatelessWidget {
  final BookingModel booking;
  final bool isArtisanView;
  final Color surfaceColor;
  final Color textColor;
  final Color primary;

  const PriceBreakdownCard({
    super.key,
    required this.booking,
    required this.isArtisanView,
    required this.surfaceColor,
    required this.textColor,
    required this.primary,
  });

  @override
  Widget build(BuildContext context) {
    if (booking.status == BookingStatus.pending) return const SizedBox.shrink();

    final hasDeposit = booking.hasMaterialDeposit;
    final hasMaterials = booking.hasMaterialsBreakdown;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppSpacing.custom16),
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
              Text(
                'Price & Safe Payment',
                style: AppTextStyles.bodySmallSemibold(
                  color: textColor.withValues(alpha: 0.55),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified_user_rounded,
                      size: 12,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Protected',
                      style: AppTextStyles.bodySmallBold(
                        color: AppColors.success,
                      ).copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (hasMaterials || hasDeposit) ...[
            _RowLine(
              label: 'Service Fee (Escrow)',
              value: booking.formattedLabor,
              textColor: textColor,
            ),
            const SizedBox(height: 8),
            if (booking.customerProvidesMaterials)
              _RowLine(
                label: 'Materials',
                value: 'Customer provides',
                textColor: textColor,
                valueColor: primary,
              )
            else if (hasMaterials)
              _RowLine(
                label: 'Materials',
                value: booking.formattedMaterials,
                textColor: textColor,
              ),
            if (booking.materialsDescription != null &&
                booking.materialsDescription!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: textColor.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.list_alt_rounded,
                      size: 16,
                      color: textColor.withValues(alpha: 0.55),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Items: ${booking.materialsDescription!}',
                        style: AppTextStyles.bodySmallRegular(
                          color: textColor.withValues(alpha: 0.75),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Divider(
                height: 1,
                color: textColor.withValues(alpha: 0.08),
              ),
            ),
          ],

          // Total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Job Price',
                style: AppTextStyles.bodyMediumBold(color: textColor),
              ),
              Text(
                booking.totalPrice,
                style: AppTextStyles.bodyLargeBold(color: primary),
              ),
            ],
          ),

          // Milestone split pill cards when materials deposit applies
          if (hasDeposit) ...[
            const SizedBox(height: 12),
            _MilestonePill(
              stepLabel: 'Materials Advance',
              amount: booking.formattedDeposit,
              statusText: isArtisanView &&
                      booking.depositStatus == DepositStatus.released
                  ? 'Credited to Wallet · Upload Receipt After Buying'
                  : booking.depositStatus.label,
              statusColor: booking.depositStatus.color,
              isDone: booking.depositStatus == DepositStatus.released,
              textColor: textColor,
            ),
            const SizedBox(height: 8),
            _MilestonePill(
              stepLabel: 'Escrow Balance (Service Fee)',
              amount: booking.formattedBalance,
              statusText: booking.status == BookingStatus.completed
                  ? 'Released to Artisan'
                  : booking.status == BookingStatus.disputed
                  ? 'Frozen Under Review'
                  : 'Held in Escrow Until Completed',
              statusColor: booking.status == BookingStatus.completed
                  ? AppColors.success
                  : booking.status == BookingStatus.disputed
                  ? AppColors.error
                  : primary,
              isDone: booking.status == BookingStatus.completed,
              textColor: textColor,
            ),
          ],
        ],
      ),
    );
  }
}

class _RowLine extends StatelessWidget {
  final String label;
  final String value;
  final Color textColor;
  final Color? valueColor;

  const _RowLine({
    required this.label,
    required this.value,
    required this.textColor,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.bodySmallRegular(
              color: textColor.withValues(alpha: 0.65),
            ),
          ),
        ),
        Text(
          value,
          style: AppTextStyles.bodySmallSemibold(
            color: valueColor ?? textColor,
          ),
        ),
      ],
    );
  }
}

class _MilestonePill extends StatelessWidget {
  final String stepLabel;
  final String amount;
  final String statusText;
  final Color statusColor;
  final bool isDone;
  final Color textColor;

  const _MilestonePill({
    required this.stepLabel,
    required this.amount,
    required this.statusText,
    required this.statusColor,
    required this.isDone,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(
            isDone ? Icons.check_circle_rounded : Icons.lock_clock_rounded,
            size: 18,
            color: statusColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stepLabel,
                  style: AppTextStyles.bodySmallSemibold(color: textColor),
                ),
                Text(
                  statusText,
                  style: AppTextStyles.bodySmallMedium(
                    color: statusColor,
                  ).copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(amount, style: AppTextStyles.bodyMediumBold(color: textColor)),
        ],
      ),
    );
  }
}

// ── 2. Material Receipt / Purchase Proof Section + Upload Sheet ───────────────

class MaterialProofSection extends StatelessWidget {
  final BookingModel booking;
  final bool isArtisanView;
  final Color surfaceColor;
  final Color textColor;
  final Color primary;
  final VoidCallback? onUploadTap;

  const MaterialProofSection({
    super.key,
    required this.booking,
    required this.isArtisanView,
    required this.surfaceColor,
    required this.textColor,
    required this.primary,
    this.onUploadTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasProof = booking.materialProofUrls.isNotEmpty;
    final showArtisanPrompt = isArtisanView && booking.needsMaterialProof;
    final showCustomerWaiting = !isArtisanView && booking.needsMaterialProof;

    if (!hasProof && !showArtisanPrompt && !showCustomerWaiting) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppSpacing.custom16),
      padding: EdgeInsets.all(AppSpacing.custom16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: showArtisanPrompt
            ? Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.45))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                hasProof
                    ? Icons.receipt_long_rounded
                    : showArtisanPrompt
                    ? Icons.camera_alt_rounded
                    : Icons.hourglass_top_rounded,
                size: 18,
                color: hasProof ? AppColors.success : const Color(0xFFD97706),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasProof
                      ? 'Materials & Receipt Proof'
                      : showArtisanPrompt
                      ? 'Upload Receipt After Buying Materials'
                      : 'Materials Receipt Pending',
                  style: AppTextStyles.bodySmallSemibold(
                    color: hasProof
                        ? textColor.withValues(alpha: 0.7)
                        : const Color(0xFFD97706),
                  ),
                ),
              ),
              if (hasProof && isArtisanView && onUploadTap != null)
                TextButton(
                  onPressed: onUploadTap,
                  child: Text(
                    'Add More',
                    style: AppTextStyles.bodySmallBold(color: primary),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (showArtisanPrompt) ...[
            Text(
              'Your ${booking.formattedDeposit} materials deposit is already in your Available Balance. '
              'Use it to buy the listed items, then snap a quick photo of the materials or receipt.',
              style: AppTextStyles.bodySmallRegular(
                color: textColor.withValues(alpha: 0.75),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onUploadTap,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFD97706),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add_a_photo_rounded, size: 18),
                label: Text(
                  'Upload Receipt',
                  style: AppTextStyles.bodySmallBold(color: Colors.white),
                ),
              ),
            ),
          ],
          if (showCustomerWaiting) ...[
            Text(
              '${booking.artisanName.split(' ').first} received ${booking.formattedDeposit} to buy your materials and will upload a photo of the receipt/items here once purchased.',
              style: AppTextStyles.bodySmallRegular(
                color: textColor.withValues(alpha: 0.72),
              ),
            ),
          ],
          if (hasProof) ...[
            SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: booking.materialProofUrls.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final url = booking.materialProofUrls[index];
                  return GestureDetector(
                    onTap: () => _openPreview(
                      context,
                      booking.materialProofUrls,
                      index,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 104,
                        height: 104,
                        color: textColor.withValues(alpha: 0.06),
                        child: Image.network(
                          url,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.broken_image_outlined,
                            color: textColor.withValues(alpha: 0.4),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (booking.materialProofNote != null &&
                booking.materialProofNote!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                booking.materialProofNote!,
                style: AppTextStyles.bodySmallRegular(
                  color: textColor.withValues(alpha: 0.75),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  void _openPreview(BuildContext context, List<String> urls, int initialIndex) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            PageView.builder(
              controller: PageController(initialPage: initialIndex),
              itemCount: urls.length,
              itemBuilder: (_, index) => InteractiveViewer(
                minScale: 0.8,
                maxScale: 4,
                child: Center(
                  child: Image.network(urls[index], fit: BoxFit.contain),
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.of(dialogContext).padding.top + 12,
              right: 16,
              child: IconButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black54,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<BookingModel?> showUploadMaterialProofSheet(
  BuildContext context,
  BookingModel booking,
) async {
  return showModalBottomSheet<BookingModel?>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.bgColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _UploadMaterialProofBody(booking: booking),
  );
}

class _UploadMaterialProofBody extends StatefulWidget {
  final BookingModel booking;
  const _UploadMaterialProofBody({required this.booking});

  @override
  State<_UploadMaterialProofBody> createState() =>
      _UploadMaterialProofBodyState();
}

class _UploadMaterialProofBodyState extends State<_UploadMaterialProofBody> {
  final _noteCtrl = TextEditingController();
  final _picker = ImagePicker();
  final _photos = <File>[];
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_photos.length >= 3) return;
    final res = await showPhotoOptionsSheet(
      context,
      isDark: context.isDark,
      primary: context.primary,
      title: 'Add Material / Receipt Photo',
      showRemove: false,
    );
    if (res == null) return;
    final src = res == PhotoOptionResult.camera
        ? ImageSource.camera
        : ImageSource.gallery;
    final picked = await _picker.pickImage(source: src, imageQuality: 80);
    if (picked == null) return;
    setState(() {
      _photos.add(File(picked.path));
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_photos.isEmpty) {
      setState(
        () => _error =
            'Please add at least 1 photo of the materials or receipt.',
      );
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final updated = await sl<BookingRemoteDataSource>().uploadMaterialProof(
        bookingId: widget.booking.id,
        photoPaths: _photos.map((f) => f.path).toList(),
        note: _noteCtrl.text,
      );
      if (!mounted) return;
      Navigator.pop(context, updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Materials receipt uploaded! The customer has been notified.',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.cyprus,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = ErrorMessage.from(e);
      });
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
              'Upload Materials Receipt',
              style: AppTextStyles.header4Bold(color: textColor),
            ),
            const SizedBox(height: 4),
            Text(
              'Add 1–3 photos of the materials or receipt you bought with the customer\'s deposit.',
              style: AppTextStyles.bodySmallRegular(
                color: textColor.withValues(alpha: 0.6),
              ),
            ),
            AppGaps.h16,
            Row(
              children: List.generate(3, (i) {
                if (i < _photos.length) {
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i < 2 ? 10 : 0),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(
                                  _photos[i],
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _photos.removeAt(i)),
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: const BoxDecoration(
                                    color: AppColors.error,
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
                if (i == _photos.length) {
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i < 2 ? 10 : 0),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: GestureDetector(
                          onTap: _pickPhoto,
                          child: Container(
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: primary.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_a_photo_rounded,
                                  color: primary,
                                  size: 24,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Add Photo',
                                  style: AppTextStyles.bodySmallMedium(
                                    color: primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }
                return Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.image_outlined,
                        color: textColor.withValues(alpha: 0.15),
                      ),
                    ),
                  ),
                );
              }),
            ),
            AppGaps.h16,
            TextField(
              controller: _noteCtrl,
              maxLines: 2,
              style: AppTextStyles.bodyMediumRegular(color: textColor),
              decoration: InputDecoration(
                hintText: 'Optional note (e.g. Bought pipes from Ikeja market)',
                hintStyle: AppTextStyles.bodySmallRegular(
                  color: textColor.withValues(alpha: 0.4),
                ),
                filled: true,
                fillColor: surfaceColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (_error != null) ...[
              AppGaps.h10,
              InlineErrorBanner(
                message: _error!,
                onDismiss: () => setState(() => _error = null),
              ),
            ],
            const SizedBox(height: 20),
            ButtonPrimary(
              text: 'Submit Receipt',
              leadingIcon: Icons.upload_rounded,
              bgColor: primary,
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

// ── 3. FixConnect Two-Sided Protection Guarantee Banner ───────────────────────

class ProtectionGuaranteeCard extends StatelessWidget {
  final BookingModel booking;
  final bool isArtisanView;
  final Color textColor;

  const ProtectionGuaranteeCard({
    super.key,
    required this.booking,
    required this.isArtisanView,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    if (booking.status == BookingStatus.pending ||
        booking.status == BookingStatus.declined ||
        booking.status == BookingStatus.cancelled) {
      return const SizedBox.shrink();
    }

    final hasClaim = booking.protectionClaimStatus != ProtectionClaimStatus.none;
    final accent = hasClaim ? const Color(0xFFD97706) : AppColors.cyprus;

    final String title;
    final String body;

    if (hasClaim) {
      title = 'Deposit Protection · ${booking.protectionClaimStatus.label}';
      body = booking.protectionClaimReason?.isNotEmpty == true
          ? 'Remaining escrow is frozen while our team processes your protection claim (${booking.protectionClaimReason}).'
          : 'Remaining escrow is safely frozen while our support team resolves your FixConnect Protection claim.';
    } else if (isArtisanView) {
      title = 'Artisan Payment Guarantee';
      body = booking.hasMaterialDeposit
          ? 'The customer pays 100% into FixConnect before you start. Your ${booking.formattedDeposit} materials money is released right away so you never spend your own cash — just upload a receipt photo after buying. Your ${booking.formattedBalance} balance auto-releases 24h after completion.'
          : 'The customer pays 100% into Safe Escrow before work begins. Your full payment is protected and auto-releases 24h after completion.';
    } else {
      title = '100% Insured by FixConnect Protection';
      body = booking.hasMaterialDeposit
          ? 'Your ${booking.formattedDeposit} materials deposit goes to this ID-verified worker to buy your items (with receipt photo required) and is 100% insured by FixConnect Deposit Protection if they fail to deliver. Your ${booking.formattedBalance} workmanship pay stays locked until you confirm the job is done.'
          : '100% of your payment stays safely locked in FixConnect Escrow until you inspect and confirm the finished job.';
    }

    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppSpacing.custom16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            hasClaim ? Icons.gpp_maybe_rounded : Icons.verified_user_rounded,
            color: accent,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.bodySmallBold(color: accent)),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: AppTextStyles.bodySmallRegular(
                    color: textColor.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── 4. Customer Accept Quote & Materials Choice Sheet ─────────────────────────

/// Lets the customer review the quote (and optionally choose "I'll buy the
/// materials myself" when enabled by the artisan), then calls `acceptQuote`
/// and returns the resulting [BookingModel] ready for `EscrowPaymentPage`.
Future<BookingModel?> showAcceptQuoteChoiceSheet(
  BuildContext context,
  BookingModel booking,
) async {
  if (!booking.hasMaterialDeposit) {
    final confirmed = await showConfirmSheet(
      context,
      icon: Icons.check_circle_rounded,
      title: 'Accept Price & Pay Safely?',
      message:
          'You are agreeing to pay ${booking.totalPrice} into FixConnect Safe Escrow. '
          'Your money stays 100% locked until you confirm the job is done.',
      confirmLabel: 'Accept & Pay Safely',
      confirmColor: AppColors.success,
    );
    if (confirmed != true || !context.mounted) return null;
    try {
      final updated = await sl<BookingRemoteDataSource>().acceptQuote(
        bookingId: booking.id,
      );
      return updated ?? booking.copyWith(status: BookingStatus.confirmed);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorMessage.from(e)),
            backgroundColor: AppColors.error,
          ),
        );
      }
      return null;
    }
  }

  return showModalBottomSheet<BookingModel?>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.bgColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _AcceptQuoteChoiceBody(booking: booking),
  );
}

class _AcceptQuoteChoiceBody extends StatefulWidget {
  final BookingModel booking;
  const _AcceptQuoteChoiceBody({required this.booking});

  @override
  State<_AcceptQuoteChoiceBody> createState() => _AcceptQuoteChoiceBodyState();
}

class _AcceptQuoteChoiceBodyState extends State<_AcceptQuoteChoiceBody> {
  bool _customerProvidesMaterials = false;
  bool _submitting = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final updated = await sl<BookingRemoteDataSource>().acceptQuote(
        bookingId: widget.booking.id,
        customerProvidesMaterials: _customerProvidesMaterials,
      );
      if (!mounted) return;
      final fallback = _customerProvidesMaterials
          ? widget.booking.copyWith(
              status: BookingStatus.confirmed,
              customerProvidesMaterials: true,
              totalAmount: widget.booking.laborAmount,
              totalPrice: widget.booking.formattedLabor,
              depositAmount: 0,
              depositPercent: 0,
              balanceAmount: widget.booking.laborAmount,
              depositStatus: DepositStatus.none,
            )
          : widget.booking.copyWith(status: BookingStatus.confirmed);
      Navigator.pop(context, updated ?? fallback);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = ErrorMessage.from(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textColor = context.textColor;
    final surfaceColor = context.surfaceColor;
    final primary = context.primary;
    final b = widget.booking;
    final payNowLabel = _customerProvidesMaterials
        ? b.formattedLabor
        : b.totalPrice;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        14,
        24,
        MediaQuery.of(context).padding.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: SheetHandle()),
            AppGaps.h16,
            Text(
              'Choose How to Handle Materials',
              style: AppTextStyles.header4Bold(color: textColor),
            ),
            const SizedBox(height: 4),
            Text(
              b.materialsDescription?.isNotEmpty == true
                  ? 'Needed: ${b.materialsDescription}'
                  : 'This job needs materials to complete.',
              style: AppTextStyles.bodySmallRegular(
                color: textColor.withValues(alpha: 0.65),
              ),
            ),
            AppGaps.h16,

            // Option 1: Artisan buys materials (Protected & Insured)
            _ChoiceCard(
              selected: !_customerProvidesMaterials,
              title: 'Artisan Buys Materials (Insured)',
              price: b.totalPrice,
              subtitle:
                  '${b.formattedDeposit} materials advance is sent upfront (receipt required) · ${b.formattedBalance} service fee stays in escrow until completion.',
              badge: 'FixConnect Buyer Protection',
              primary: primary,
              surfaceColor: surfaceColor,
              textColor: textColor,
              onTap: () => setState(() => _customerProvidesMaterials = false),
            ),

            // Option 2: Customer buys materials themselves (when allowed)
            if (b.allowCustomerMaterials && b.laborAmount > 0) ...[
              const SizedBox(height: 12),
              _ChoiceCard(
                selected: _customerProvidesMaterials,
                title: 'I Will Provide Materials',
                price: b.formattedLabor,
                subtitle:
                    'Supply the listed items yourself. Pay the service fee only — 100% held in escrow until completed.',
                badge: 'No Upfront Advance',
                primary: primary,
                surfaceColor: surfaceColor,
                textColor: textColor,
                onTap: () => setState(() => _customerProvidesMaterials = true),
              ),
            ],

            if (_error != null) ...[
              AppGaps.h10,
              InlineErrorBanner(
                message: _error!,
                onDismiss: () => setState(() => _error = null),
              ),
            ],
            const SizedBox(height: 20),
            ButtonPrimary(
              text: 'Proceed to Payment · $payNowLabel',
              leadingIcon: Icons.lock_rounded,
              bgColor: AppColors.success,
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

class _ChoiceCard extends StatelessWidget {
  final bool selected;
  final String title;
  final String price;
  final String subtitle;
  final String badge;
  final Color primary;
  final Color surfaceColor;
  final Color textColor;
  final VoidCallback onTap;

  const _ChoiceCard({
    required this.selected,
    required this.title,
    required this.price,
    required this.subtitle,
    required this.badge,
    required this.primary,
    required this.surfaceColor,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? primary.withValues(alpha: 0.08) : surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? primary : textColor.withValues(alpha: 0.14),
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected ? primary : textColor.withValues(alpha: 0.4),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: AppTextStyles.bodyMediumBold(color: textColor),
                  ),
                ),
                Text(price, style: AppTextStyles.bodyMediumBold(color: primary)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: AppTextStyles.bodySmallRegular(
                color: textColor.withValues(alpha: 0.68),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                badge,
                style: AppTextStyles.bodySmallSemibold(
                  color: AppColors.success,
                ).copyWith(fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
