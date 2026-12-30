import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/constants/flutterwave_config.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:fix_connect_mobile/core/widgets/button_primary.dart';
import 'package:fix_connect_mobile/features/bookings/data/models/booking_model.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/cubit/escrow_payment_cubit.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/cubit/auth_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutterwave_standard/flutterwave.dart';
import 'package:intl/intl.dart';

class EscrowPaymentPage extends StatefulWidget {
  final BookingModel booking;

  const EscrowPaymentPage({super.key, required this.booking});

  @override
  State<EscrowPaymentPage> createState() => _EscrowPaymentPageState();
}

class _EscrowPaymentPageState extends State<EscrowPaymentPage> {
  final String _currency = EscrowPaymentCubit.defaultCurrency;

  BookingModel get booking => widget.booking;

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
            'Safe Payment',
            style: AppTextStyles.header4Bold(color: textColor),
          ),
          centerTitle: true,
        ),
        body: BlocConsumer<EscrowPaymentCubit, EscrowPaymentState>(
          listener: (context, state) {
            if (state is EscrowPaymentSuccess) {
              _showSuccessSheet(context);
            } else if (state is EscrowPaymentError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    state.message,
                    style: const TextStyle(color: Colors.white),
                  ),
                  backgroundColor: AppColors.error,
                ),
              );
            }
          },
          builder: (context, state) {
            final isLoading =
                state is EscrowPaymentCharging ||
                state is EscrowPaymentVerifying;
            final isPaid = state is EscrowPaymentSuccess;

            return SingleChildScrollView(
              padding: EdgeInsets.all(AppSpacing.custom24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Escrow & Deposit Protection explainer ────────────────
                  _EscrowInfoBanner(
                    booking: booking,
                    textColor: textColor,
                    surfaceColor: surfaceColor,
                    primary: primary,
                  ),
                  AppGaps.h24,

                  // ── Artisan card ─────────────────────────────────────────
                  _ArtisanCard(
                    booking: booking,
                    textColor: textColor,
                    surfaceColor: surfaceColor,
                  ),
                  AppGaps.h24,

                  // ── Payment breakdown ────────────────────────────────────
                  _PaymentBreakdown(
                    booking: booking,
                    textColor: textColor,
                    surfaceColor: surfaceColor,
                    primary: primary,
                  ),
                  AppGaps.h24,

                  // ── How safe payment works (adapts to deposit vs standard)
                  _EscrowTimeline(
                    booking: booking,
                    textColor: textColor,
                    surfaceColor: surfaceColor,
                    primary: primary,
                  ),
                  AppGaps.h32,

                  // ── Pay button ───────────────────────────────────────────
                  ButtonPrimary(
                    text: isPaid
                        ? 'Payment Completed'
                        : 'Pay ${booking.totalPrice} Now',
                    leadingIcon: isPaid
                        ? Icons.check_circle_rounded
                        : Icons.lock_rounded,
                    bgColor: isPaid ? AppColors.success : primary,
                    isLoading: isLoading,
                    enabled: !isLoading && !isPaid,
                    onTap: () => _chargeWithFlutterwave(context),
                  ),
                  AppGaps.h10,
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lock_rounded,
                          size: 14,
                          color: textColor.withValues(alpha: 0.4),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Secured by Flutterwave · FixConnect Protection',
                          style: AppTextStyles.bodySmallMedium(
                            color: textColor.withValues(alpha: 0.45),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: MediaQuery.of(context).padding.bottom + 24),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Launch Flutterwave Standard SDK checkout (handles UI in-app).
  Future<void> _chargeWithFlutterwave(BuildContext context) async {
    if (FlutterwaveConfig.publicKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Payment gateway key is not configured for this build.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final cubit = context.read<EscrowPaymentCubit>();

    // Step 1: Call backend to create payment record and get the tx_ref.
    final txRef = await cubit.initiate(
      bookingId: booking.id,
      currency: _currency,
    );
    if (txRef == null || !context.mounted) return;

    // Step 2: Get current user info for the customer object.
    final authState = context.read<AuthCubit>().state;
    String email = 'customer@fixconnect.app';
    String name = 'Customer';
    String phone = '';
    if (authState is AuthAuthenticated && authState.user != null) {
      email = authState.user!.email;
      name = authState.user!.name;
      phone = authState.user!.phone;
    }

    // Parse amount from booking (remove currency symbol and commas)
    final rawPrice = booking.totalAmount != null
        ? booking.totalAmount!.toStringAsFixed(0)
        : booking.totalPrice.replaceAll(RegExp(r'[₦,\s]'), '');

    final customer = Customer(name: name, phoneNumber: phone, email: email);

    // Step 3: Launch SDK with the SAME tx_ref the backend knows about.
    final flutterwave = Flutterwave(
      publicKey: FlutterwaveConfig.publicKey,
      currency: _currency,
      redirectUrl: FlutterwaveConfig.redirectUrl,
      txRef: txRef,
      amount: rawPrice,
      customer: customer,
      paymentOptions: 'ussd, card, banktransfer, barter, payattitude',
      customization: Customization(
        title: 'FixConnect Safe Payment',
        description: 'Payment for ${booking.service} by ${booking.artisanName}',
      ),
      isTestMode: FlutterwaveConfig.isTestMode,
    );

    try {
      final response = await flutterwave.charge(context);
      if (!context.mounted) return;

      debugPrint(
        '[EscrowPayment] SDK response: status=${response.status}, txRef=${response.txRef}',
      );

      if (response.status == 'successful' || response.status == 'completed') {
        await cubit.verifyAfterCharge(
          bookingId: booking.id,
          txRef: response.txRef ?? txRef,
        );
      } else if (response.status == 'cancelled') {
        cubit.reset();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Payment cancelled.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      } else {
        cubit.reset();
      }
    } catch (e) {
      debugPrint('[EscrowPayment] SDK error: $e');
      if (context.mounted) {
        cubit.reset();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showSuccessSheet(BuildContext context) {
    final primary = context.primary;
    final textColor = context.textColor;
    final bgColor = context.bgColor;
    final firstName = booking.artisanName.split(' ').first;

    Navigator.of(context).popUntil((route) => route is! PopupRoute);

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
                color: AppColors.success.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shield_rounded,
                color: AppColors.success,
                size: 32,
              ),
            ),
            AppGaps.h16,
            Text(
              'Payment Secured!',
              style: AppTextStyles.header4Bold(color: textColor),
            ),
            AppGaps.h8,
            Text(
              booking.hasMaterialDeposit
                  ? 'Your ${booking.totalPrice} is secured! $firstName has received '
                        'the ${booking.formattedDeposit} materials deposit to buy your items '
                        'and will upload a receipt photo once purchased.'
                  : 'Your ${booking.totalPrice} is safely held in FixConnect Escrow. '
                        '$firstName has been notified and will begin work as scheduled.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMediumRegular(
                color: textColor.withValues(alpha: 0.65),
              ),
            ),
            AppGaps.h10,
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.cyprus.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.verified_user_rounded,
                    color: AppColors.cyprus,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      booking.hasMaterialDeposit
                          ? 'Your ${booking.formattedDeposit} deposit is insured by FixConnect Deposit Protection, and your ${booking.formattedBalance} workmanship pay stays locked until you confirm the job is done.'
                          : 'Funds will be released to $firstName only after you confirm the job is complete.',
                      style: AppTextStyles.bodySmallMedium(
                        color: textColor.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            ButtonPrimary(
              text: 'View My Bookings',
              bgColor: primary,
              onTap: () {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRoutes.home,
                  (r) => false,
                  arguments: 2,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ── Escrow Info Banner ────────────────────────────────────────────────────────

class _EscrowInfoBanner extends StatelessWidget {
  final BookingModel booking;
  final Color textColor, surfaceColor, primary;

  const _EscrowInfoBanner({
    required this.booking,
    required this.textColor,
    required this.surfaceColor,
    required this.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppSpacing.custom16),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primary.withValues(alpha: 0.15)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.verified_user_rounded, color: primary, size: 20),
          ),
          SizedBox(width: AppSpacing.custom12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  booking.hasMaterialDeposit
                      ? 'Protected Materials + Escrow'
                      : 'Protected by Safe Escrow',
                  style: AppTextStyles.bodyMediumBold(color: primary),
                ),
                const SizedBox(height: 4),
                Text(
                  booking.hasMaterialDeposit
                      ? 'You pay once safely into FixConnect. The verified worker gets ${booking.formattedDeposit} right away to buy your items (with receipt photo required and 100% insured by FixConnect Protection). Your ${booking.formattedBalance} workmanship pay stays locked until done.'
                      : 'Your payment is held securely until the job is done. '
                            'You only release funds when you\'re satisfied.',
                  style: AppTextStyles.bodySmallRegular(
                    color: textColor.withValues(alpha: 0.68),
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

// ── Artisan Card ──────────────────────────────────────────────────────────────

class _ArtisanCard extends StatelessWidget {
  final BookingModel booking;
  final Color textColor, surfaceColor;

  const _ArtisanCard({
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
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: booking.artisanBadgeColor.withValues(alpha: 0.15),
            child: Text(
              booking.artisanInitials,
              style: AppTextStyles.bodySmallBold(
                color: booking.artisanBadgeColor,
              ),
            ),
          ),
          SizedBox(width: AppSpacing.custom12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  booking.artisanName,
                  style: AppTextStyles.bodyMediumBold(color: textColor),
                ),
                Text(
                  booking.service,
                  style: AppTextStyles.bodySmallRegular(
                    color: textColor.withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${DateFormat('EEE, d MMM yyyy').format(booking.scheduledDate)} · ${booking.timeSlot}',
                  style: AppTextStyles.bodySmallMedium(
                    color: textColor.withValues(alpha: 0.45),
                  ),
                ),
                if (booking.artisanPhone != null &&
                    booking.artisanPhone!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.phone_outlined,
                        size: 13,
                        color: textColor.withValues(alpha: 0.55),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          booking.artisanPhone!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmallMedium(
                            color: textColor.withValues(alpha: 0.65),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Payment Breakdown ─────────────────────────────────────────────────────────

class _PaymentBreakdown extends StatelessWidget {
  final BookingModel booking;
  final Color textColor, surfaceColor, primary;

  const _PaymentBreakdown({
    required this.booking,
    required this.textColor,
    required this.surfaceColor,
    required this.primary,
  });

  @override
  Widget build(BuildContext context) {
    final hasDeposit = booking.hasMaterialDeposit;

    return Container(
      padding: EdgeInsets.all(AppSpacing.custom16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Payment Summary',
            style: AppTextStyles.bodyLargeBold(color: textColor),
          ),
          AppGaps.h16,
          if (hasDeposit) ...[
            _SummaryRow(
              label: 'Service Fee (Held in Escrow)',
              value: booking.formattedLabor,
              textColor: textColor,
            ),
            const SizedBox(height: 10),
            _SummaryRow(
              label: 'Materials Advance (Paid Upfront)',
              value: booking.formattedMaterials,
              textColor: textColor,
            ),
            if (booking.materialsDescription != null &&
                booking.materialsDescription!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Items: ${booking.materialsDescription}',
                style: AppTextStyles.bodySmallRegular(
                  color: textColor.withValues(alpha: 0.55),
                ),
              ),
            ],
            const SizedBox(height: 10),
            _SummaryRow(
              label: 'Buyer Protection',
              value: 'Included',
              textColor: textColor,
              valueColor: AppColors.success,
            ),
          ] else ...[
            _SummaryRow(
              label: booking.customerProvidesMaterials
                  ? 'Service Fee (Customer Supplies Materials)'
                  : 'Service Fee',
              value: booking.totalPrice,
              textColor: textColor,
            ),
            const SizedBox(height: 10),
            _SummaryRow(
              label: 'Escrow protection',
              value: 'Free',
              textColor: textColor,
              valueColor: AppColors.success,
            ),
            const SizedBox(height: 10),
            _SummaryRow(
              label: 'Platform fee',
              value: 'Included',
              textColor: textColor,
              valueColor: textColor.withValues(alpha: 0.45),
            ),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: textColor.withValues(alpha: 0.1)),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Due Now',
                style: AppTextStyles.bodyLargeBold(color: textColor),
              ),
              Text(
                booking.totalPrice,
                style: AppTextStyles.bodyLargeBold(color: primary),
              ),
            ],
          ),
          if (hasDeposit) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'How it splits: ${booking.formattedDeposit} goes to this ID-verified worker to buy your materials (insured by FixConnect) · ${booking.formattedBalance} stays locked until you confirm the job is done.',
                style: AppTextStyles.bodySmallRegular(
                  color: textColor.withValues(alpha: 0.72),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label, value;
  final Color textColor;
  final Color? valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    required this.textColor,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.bodyMediumRegular(
              color: textColor.withValues(alpha: 0.65),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: AppTextStyles.bodyMediumSemibold(
            color: valueColor ?? textColor,
          ),
        ),
      ],
    );
  }
}

// ── Escrow Timeline ───────────────────────────────────────────────────────────

class _EscrowTimeline extends StatelessWidget {
  final BookingModel booking;
  final Color textColor, surfaceColor, primary;

  const _EscrowTimeline({
    required this.booking,
    required this.textColor,
    required this.surfaceColor,
    required this.primary,
  });

  List<(IconData, String, String)> get _steps {
    if (booking.hasMaterialDeposit) {
      return [
        (
          Icons.payment_rounded,
          '1. Pay Once Safely',
          'Full ${booking.totalPrice} is secured by FixConnect',
        ),
        (
          Icons.receipt_long_rounded,
          '2. Materials Bought & Receipt Uploaded',
          'Verified worker gets ${booking.formattedDeposit} right away to buy your items (100% insured) and snaps a receipt photo',
        ),
        (
          Icons.check_circle_rounded,
          '3. Workmanship Released When Done',
          'Remaining ${booking.formattedBalance} stays locked until you inspect and confirm the finished job',
        ),
      ];
    }
    return const [
      (Icons.payment_rounded, 'You Pay', 'Funds are charged safely once'),
      (
        Icons.shield_rounded,
        'Escrow Holds',
        '100% of your money is held securely by FixConnect',
      ),
      (Icons.construction_rounded, 'Artisan Works', 'Artisan completes the job'),
      (
        Icons.check_circle_rounded,
        'You Confirm',
        'Confirm satisfaction to release payment to the artisan',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    return Container(
      padding: EdgeInsets.all(AppSpacing.custom16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            booking.hasMaterialDeposit
                ? 'How Protected Materials Payment Works'
                : 'How Safe Payment Works',
            style: AppTextStyles.bodyLargeBold(color: textColor),
          ),
          AppGaps.h16,
          ...List.generate(steps.length, (i) {
            final step = steps[i];
            final isLast = i == steps.length - 1;
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 32,
                    child: Column(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(step.$1, size: 14, color: primary),
                        ),
                        if (!isLast)
                          Expanded(
                            child: Container(
                              width: 2,
                              color: primary.withValues(alpha: 0.15),
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(width: AppSpacing.custom12),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            step.$2,
                            style: AppTextStyles.bodyMediumSemibold(
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            step.$3,
                            style: AppTextStyles.bodySmallRegular(
                              color: textColor.withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
