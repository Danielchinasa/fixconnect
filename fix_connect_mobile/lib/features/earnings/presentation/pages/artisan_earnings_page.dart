import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:fix_connect_mobile/core/widgets/button_primary.dart';
import 'package:fix_connect_mobile/core/widgets/sheet_handle.dart';
import 'package:fix_connect_mobile/features/bookings/data/models/booking_model.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/cubit/artisan_orders_cubit.dart';
import 'package:fix_connect_mobile/features/earnings/data/models/earnings_models.dart';
import 'package:fix_connect_mobile/features/home/domain/repositories/artisans_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

class ArtisanEarningsPage extends StatefulWidget {
  const ArtisanEarningsPage({super.key});

  @override
  State<ArtisanEarningsPage> createState() => _ArtisanEarningsPageState();
}

class _ArtisanEarningsPageState extends State<ArtisanEarningsPage> {
  static const Map<String, String> _bankCodes = {
    'OPay': '999992',
    'PalmPay': '999991',
    'Kuda': '50211',
    'GTBank': '058',
    'Access Bank': '044',
    'Zenith Bank': '057',
    'First Bank': '011',
    'UBA': '033',
  };

  ArtisanEarnings? _earnings;
  PayoutBankAccount? _bank;
  List<WithdrawalRecord> _withdrawals = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final repo = sl<ArtisansRepository>();
    final results = await Future.wait([
      repo.getEarnings(),
      repo.getPayoutAccount(),
      repo.getWithdrawals(),
    ]);
    if (!mounted) return;
    setState(() {
      final earningsRes = results[0] as Result<ArtisanEarnings>;
      if (earningsRes is Ok<ArtisanEarnings>) {
        _earnings = earningsRes.value;
      }
      final bankRes = results[1] as Result<PayoutBankAccount>;
      if (bankRes is Ok<PayoutBankAccount> && bankRes.value.isConfigured) {
        _bank = bankRes.value;
      } else if (bankRes is Ok<PayoutBankAccount>) {
        _bank = null;
      }
      final withdrawalsRes = results[2] as Result<List<WithdrawalRecord>>;
      if (withdrawalsRes is Ok<List<WithdrawalRecord>>) {
        _withdrawals = withdrawalsRes.value;
      }
    });
  }

  double _parsePrice(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(cleaned) ?? 0;
  }

  String _formatNaira(double amount) {
    final formatter = NumberFormat('#,##0', 'en_NG');
    return '₦${formatter.format(amount)}';
  }

  Future<void> _openBankSetupSheet() async {
    const banks = [
      'OPay',
      'PalmPay',
      'Kuda',
      'GTBank',
      'Access Bank',
      'Zenith Bank',
      'First Bank',
      'UBA',
    ];

    String selectedBank = _bank?.bankName ?? banks.first;
    final accountNoCtrl = TextEditingController(text: _bank?.accountNumber);
    final accountNameCtrl = TextEditingController(text: _bank?.accountName);
    bool isResolving = false;
    bool isSaving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final textColor = ctx.textColor;
          final surfaceColor = ctx.surfaceColor;
          final primary = ctx.primary;

          return Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              14,
              24,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(child: SheetHandle()),
                  AppGaps.h16,
                  Text(
                    'Bank Account for Payouts',
                    style: AppTextStyles.header4Bold(color: textColor),
                  ),
                  AppGaps.h4,
                  Text(
                    'Enter the account where we should send your money.',
                    style: AppTextStyles.bodySmallRegular(
                      color: textColor.withValues(alpha: 0.65),
                    ),
                  ),
                  AppGaps.h16,
                  Text(
                    'Choose Bank',
                    style: AppTextStyles.bodySmallSemibold(color: textColor),
                  ),
                  AppGaps.h8,
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: banks.map((bank) {
                      final selected = selectedBank == bank;
                      return GestureDetector(
                        onTap: () => setSheetState(() => selectedBank = bank),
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
                            bank,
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
                    controller: accountNoCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 10,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: AppTextStyles.bodyMediumRegular(color: textColor),
                    decoration: InputDecoration(
                      labelText: '10-Digit Account Number',
                      counterText: '',
                      filled: true,
                      fillColor: surfaceColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: TextButton(
                        onPressed: isResolving
                            ? null
                            : () async {
                                final num = accountNoCtrl.text.trim();
                                final code = _bankCodes[selectedBank];
                                if (num.length != 10 || code == null) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Enter a 10-digit account number first.',
                                      ),
                                      backgroundColor: AppColors.error,
                                    ),
                                  );
                                  return;
                                }
                                setSheetState(() => isResolving = true);
                                final res = await sl<ArtisansRepository>()
                                    .resolveBankAccount(
                                      bankCode: code,
                                      accountNumber: num,
                                    );
                                if (!ctx.mounted) return;
                                setSheetState(() => isResolving = false);
                                if (res is Ok<String>) {
                                  accountNameCtrl.text = res.value;
                                } else if (res is Err<String>) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(res.failure.message),
                                      backgroundColor: AppColors.error,
                                    ),
                                  );
                                }
                              },
                        child: isResolving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(
                                'Verify',
                                style: AppTextStyles.bodySmallBold(
                                  color: primary,
                                ),
                              ),
                      ),
                    ),
                  ),
                  AppGaps.h10,
                  TextField(
                    controller: accountNameCtrl,
                    textCapitalization: TextCapitalization.words,
                    style: AppTextStyles.bodyMediumRegular(color: textColor),
                    decoration: InputDecoration(
                      labelText: 'Account Name',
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
                    text: 'Save Bank Account',
                    bgColor: primary,
                    isLoading: isSaving,
                    onTap: () async {
                      final num = accountNoCtrl.text.trim();
                      final name = accountNameCtrl.text.trim();
                      if (num.length != 10 || name.isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Please enter a 10-digit account number and name.',
                            ),
                            backgroundColor: AppColors.error,
                          ),
                        );
                        return;
                      }
                      setSheetState(() => isSaving = true);
                      final res = await sl<ArtisansRepository>()
                          .upsertPayoutAccount(
                            bankName: selectedBank,
                            accountNumber: num,
                            accountName: name,
                            bankCode: _bankCodes[selectedBank],
                          );
                      if (!ctx.mounted) return;
                      setSheetState(() => isSaving = false);
                      if (res is Err<PayoutBankAccount>) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text(res.failure.message),
                            backgroundColor: AppColors.error,
                          ),
                        );
                        return;
                      }
                      final saved = (res as Ok<PayoutBankAccount>).value;
                      Navigator.pop(ctx);
                      if (!mounted) return;
                      setState(() => _bank = saved);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Bank account saved.',
                            style: TextStyle(color: Colors.white),
                          ),
                          backgroundColor: AppColors.cyprus,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openWithdrawSheet(double available) async {
    if (_bank == null) {
      await _openBankSetupSheet();
      if (_bank == null) return;
    }

    if (available <= 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No money available to withdraw yet.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final amountCtrl = TextEditingController(
      text: available.toStringAsFixed(0),
    );

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final textColor = ctx.textColor;
        final surfaceColor = ctx.surfaceColor;
        final primary = ctx.primary;

        return Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            14,
            24,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(child: SheetHandle()),
                AppGaps.h16,
                Text(
                  'Withdraw Money',
                  style: AppTextStyles.header4Bold(color: textColor),
                ),
                AppGaps.h4,
                Text(
                  'Available: ${_formatNaira(available)}',
                  style: AppTextStyles.bodySmallSemibold(color: primary),
                ),
                AppGaps.h16,
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.account_balance_rounded,
                        color: primary,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _bank!.bankName,
                              style: AppTextStyles.bodyMediumBold(
                                color: textColor,
                              ),
                            ),
                            Text(
                              '${_bank!.accountNumber} · ${_bank!.accountName}',
                              style: AppTextStyles.bodySmallRegular(
                                color: textColor.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                AppGaps.h16,
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: AppTextStyles.header4Bold(color: textColor),
                  decoration: InputDecoration(
                    labelText: 'Amount (₦)',
                    prefixText: '₦ ',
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
                    text: 'Request Withdrawal',
                    bgColor: primary,
                    onTap: () async {
                      final entered =
                          double.tryParse(amountCtrl.text.trim()) ?? 0;
                      if (entered <= 0 || entered > available) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Enter an amount between ₦1 and ${_formatNaira(available)}.',
                            ),
                            backgroundColor: AppColors.error,
                          ),
                        );
                        return;
                      }
                      final res = await sl<ArtisansRepository>()
                          .requestWithdrawal(entered);
                      if (!ctx.mounted) return;
                      if (res is Err<WithdrawalRecord>) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text(res.failure.message),
                            backgroundColor: AppColors.error,
                          ),
                        );
                        return;
                      }
                      Navigator.pop(ctx);
                      await _loadData();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Withdrawal of ${_formatNaira(entered)} requested!',
                            style: const TextStyle(color: Colors.white),
                          ),
                          backgroundColor: AppColors.cyprus,
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = context.isDark;
    final textColor = context.textColor;
    final surfaceColor = context.surfaceColor;
    final primary = context.primary;
    final accent = isDark ? AppColors.sand : primary;

    return SafeArea(
      child: BlocBuilder<ArtisanOrdersCubit, ArtisanOrdersState>(
        builder: (context, state) {
          final orders = state is ArtisanOrdersLoaded
              ? state.orders
              : const <BookingModel>[];

          final completedOrders = orders
              .where((b) => b.status == BookingStatus.completed)
              .toList();
          final pendingEscrowOrders = orders
              .where(
                (b) =>
                    b.status == BookingStatus.inProgress ||
                    b.status == BookingStatus.pendingConfirmation,
              )
              .toList();

          final totalEarned =
              _earnings?.totalEarned ??
              completedOrders.fold<double>(
                0,
                (sum, b) => sum + _parsePrice(b.totalPrice),
              );
          final pendingEscrow =
              _earnings?.pendingEscrow ??
              pendingEscrowOrders.fold<double>(
                0,
                (sum, b) => sum + _parsePrice(b.totalPrice),
              );
          final totalWithdrawn = _withdrawals.fold<double>(
            0,
            (sum, w) => sum + w.amount,
          );
          final available =
              _earnings?.availableBalance ??
              (totalEarned - totalWithdrawn).clamp(0.0, double.infinity);

          return RefreshIndicator(
            color: primary,
            onRefresh: () async {
              await Future.wait([
                _loadData(),
                context.read<ArtisanOrdersCubit>().load(),
              ]);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(
                AppSpacing.custom16,
                AppSpacing.custom16,
                AppSpacing.custom16,
                MediaQuery.of(context).padding.bottom + 80,
              ),
              children: [
                Text(
                  'Earnings',
                  style: theme.textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                Text(
                  'See your job money and withdraw to your bank',
                  style: AppTextStyles.bodySmallRegular(
                    color: textColor.withValues(alpha: 0.55),
                  ),
                ),
                AppGaps.h16,

                // ── Main Cyprus Balance Card ──────────────────────────────
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.cyprus,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ready to Withdraw',
                        style: AppTextStyles.bodySmallMedium(
                          color: AppColors.sand.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _formatNaira(available),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _MiniStat(
                              label: 'Total Earned',
                              value: _formatNaira(totalEarned),
                            ),
                          ),
                          Expanded(
                            child: _MiniStat(
                              label: 'In Progress',
                              value: _formatNaira(pendingEscrow),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _openWithdrawSheet(available),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.sand,
                            foregroundColor: AppColors.cyprus,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                          icon: const Icon(Icons.account_balance_wallet_rounded, size: 18),
                          label: Text(
                            'Withdraw Money',
                            style: AppTextStyles.bodyMediumBold(
                              color: AppColors.cyprus,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                AppGaps.h16,

                // ── Payout Bank Account Card ──────────────────────────────
                Container(
                  padding: EdgeInsets.all(AppSpacing.custom16),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.account_balance_rounded,
                          color: accent,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _bank == null
                                  ? 'No Bank Account Added'
                                  : _bank!.bankName,
                              style: AppTextStyles.bodyMediumBold(
                                color: textColor,
                              ),
                            ),
                            Text(
                              _bank == null
                                  ? 'Add where we should send your money'
                                  : '${_bank!.accountNumber} · ${_bank!.accountName}',
                              style: AppTextStyles.bodySmallRegular(
                                color: textColor.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: _openBankSetupSheet,
                        child: Text(
                          _bank == null ? 'Add' : 'Change',
                          style: AppTextStyles.bodySmallBold(color: accent),
                        ),
                      ),
                    ],
                  ),
                ),
                AppGaps.h24,

                // ── Withdrawals History ───────────────────────────────────
                if (_withdrawals.isNotEmpty) ...[
                  Text(
                    'Withdrawals',
                    style: AppTextStyles.bodyLargeBold(color: textColor),
                  ),
                  AppGaps.h10,
                  ..._withdrawals.map(
                    (w) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: EdgeInsets.all(AppSpacing.custom14),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.arrow_upward_rounded,
                            color: accent,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${w.bankName} · ${w.accountNumber}',
                                  style: AppTextStyles.bodyMediumSemibold(
                                    color: textColor,
                                  ),
                                ),
                                Text(
                                  DateFormat(
                                    'd MMM yyyy, h:mm a',
                                  ).format(w.createdAt),
                                  style: AppTextStyles.bodySmallRegular(
                                    color: textColor.withValues(alpha: 0.55),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _formatNaira(w.amount),
                                style: AppTextStyles.bodyMediumBold(
                                  color: textColor,
                                ),
                              ),
                              Text(
                                w.status,
                                style: AppTextStyles.bodySmallMedium(
                                  color: switch (w.status) {
                                    'COMPLETED' => AppColors.success,
                                    'FAILED' => AppColors.error,
                                    'PROCESSING' => primary,
                                    _ => const Color(0xFFF59E0B),
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  AppGaps.h16,
                ],

                // ── Job Payments ──────────────────────────────────────────
                Text(
                  'Job Payments',
                  style: AppTextStyles.bodyLargeBold(color: textColor),
                ),
                AppGaps.h10,
                if (completedOrders.isEmpty && pendingEscrowOrders.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.payments_outlined,
                          size: 40,
                          color: accent.withValues(alpha: 0.35),
                        ),
                        AppGaps.h8,
                        Text(
                          'No payments yet',
                          style: AppTextStyles.bodyMediumSemibold(
                            color: textColor,
                          ),
                        ),
                        Text(
                          'Money from completed jobs will show here.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodySmallRegular(
                            color: textColor.withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...[...pendingEscrowOrders, ...completedOrders].map(
                    (b) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: EdgeInsets.all(AppSpacing.custom14),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            b.status == BookingStatus.completed
                                ? Icons.check_circle_rounded
                                : Icons.lock_clock_rounded,
                            color: b.status == BookingStatus.completed
                                ? AppColors.success
                                : const Color(0xFFF59E0B),
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  b.service,
                                  style: AppTextStyles.bodyMediumSemibold(
                                    color: textColor,
                                  ),
                                ),
                                Text(
                                  '${b.customerName ?? 'Customer'} · ${DateFormat('d MMM yyyy').format(b.scheduledDate)}',
                                  style: AppTextStyles.bodySmallRegular(
                                    color: textColor.withValues(alpha: 0.55),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                b.totalPrice,
                                style: AppTextStyles.bodyMediumBold(
                                  color: accent,
                                ),
                              ),
                              Text(
                                b.status == BookingStatus.completed
                                    ? 'Paid'
                                    : 'On Hold',
                                style: AppTextStyles.bodySmallMedium(
                                  color: b.status == BookingStatus.completed
                                      ? AppColors.success
                                      : const Color(0xFFF59E0B),
                                ),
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
        },
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.bodySmallRegular(
            color: AppColors.sand.withValues(alpha: 0.75),
          ),
        ),
        Text(
          value,
          style: AppTextStyles.bodyLargeBold(color: Colors.white),
        ),
      ],
    );
  }
}
