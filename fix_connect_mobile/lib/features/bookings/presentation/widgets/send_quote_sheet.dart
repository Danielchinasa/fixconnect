import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/core/errors/error_message.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:fix_connect_mobile/core/widgets/action_button.dart';
import 'package:fix_connect_mobile/core/widgets/inline_error_banner.dart';
import 'package:fix_connect_mobile/features/bookings/data/datasources/booking_remote_datasource.dart';
import 'package:fix_connect_mobile/features/bookings/data/models/booking_model.dart';
import 'package:fix_connect_mobile/features/bookings/domain/deposit_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Itemized quote bottom sheet for artisans.
///
/// Separates Service Fee (always locked in escrow until job completion) from
/// optional Materials Advance (credited immediately when the customer pays so
/// the artisan buys items with the customer's money and uploads a receipt photo
/// afterwards).
class SendQuoteSheet extends StatefulWidget {
  final BookingModel booking;
  final VoidCallback onQuoteSent;

  const SendQuoteSheet({
    super.key,
    required this.booking,
    required this.onQuoteSent,
  });

  @override
  State<SendQuoteSheet> createState() => _SendQuoteSheetState();
}

class _SendQuoteSheetState extends State<SendQuoteSheet> {
  final _laborController = TextEditingController();
  final _materialsController = TextEditingController();
  final _materialsDescController = TextEditingController();

  bool _needsMaterialsAdvance = false;
  bool _allowCustomerMaterials = true;
  bool _loading = false;
  String? _laborError;
  String? _materialsError;
  String? _descError;
  String? _apiError;

  static const _quickMaterialChips = [
    'Pipes & fittings',
    'Wires & sockets',
    'Spare parts',
    'Paint & brushes',
    'AC gas / coolant',
    'Cement & sand',
  ];

  @override
  void initState() {
    super.initState();
    _laborController.addListener(_recompute);
    _materialsController.addListener(_recompute);
  }

  void _recompute() => setState(() {});

  @override
  void dispose() {
    _laborController.dispose();
    _materialsController.dispose();
    _materialsDescController.dispose();
    super.dispose();
  }

  double _parseAmount(TextEditingController ctrl) {
    final cleaned = ctrl.text.trim().replaceAll(',', '');
    return double.tryParse(cleaned) ?? 0;
  }

  DepositQuoteCalculation get _calc => DepositPolicy.calculate(
    laborAmount: _parseAmount(_laborController),
    materialsAmount: _needsMaterialsAdvance
        ? _parseAmount(_materialsController)
        : 0,
    requiresMaterialDeposit: _needsMaterialsAdvance,
  );

  void _appendChip(String chip) {
    final current = _materialsDescController.text.trim();
    if (current.isEmpty) {
      _materialsDescController.text = chip;
    } else if (!current.toLowerCase().contains(chip.toLowerCase())) {
      _materialsDescController.text = '$current, $chip';
    }
    _materialsDescController.selection = TextSelection.fromPosition(
      TextPosition(offset: _materialsDescController.text.length),
    );
    setState(() => _descError = null);
  }

  Future<void> _submit() async {
    final labor = _parseAmount(_laborController);
    final materials = _needsMaterialsAdvance
        ? _parseAmount(_materialsController)
        : 0.0;
    final desc = _materialsDescController.text.trim();

    String? laborErr;
    String? materialsErr;
    String? descErr;

    if (labor <= 0) {
      laborErr = 'Enter your service fee';
    }
    if (_needsMaterialsAdvance) {
      if (materials <= 0) {
        materialsErr = 'Enter the cost of materials';
      }
      if (desc.isEmpty) {
        descErr = 'List the materials needed for this job';
      }
    }

    if (laborErr != null || materialsErr != null || descErr != null) {
      setState(() {
        _laborError = laborErr;
        _materialsError = materialsErr;
        _descError = descErr;
      });
      return;
    }

    setState(() {
      _loading = true;
      _laborError = null;
      _materialsError = null;
      _descError = null;
      _apiError = null;
    });

    try {
      await sl<BookingRemoteDataSource>().sendQuote(
        bookingId: widget.booking.id,
        laborAmount: labor,
        materialsAmount: materials,
        requiresMaterialDeposit: _needsMaterialsAdvance,
        materialsDescription: _needsMaterialsAdvance ? desc : null,
        allowCustomerMaterials: _allowCustomerMaterials,
      );
      if (mounted) {
        Navigator.of(context).pop();
        widget.onQuoteSent();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _apiError = ErrorMessage.from(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = context.primary;
    final surfaceColor = context.surfaceColor;
    final textColor = context.textColor;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final calc = _calc;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bottomInset),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: textColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),

            Text(
              'Create Quote',
              style: AppTextStyles.header4Bold(color: textColor),
            ),
            const SizedBox(height: 4),
            Text(
              'Enter your service fee and optionally include materials to be paid upfront.',
              style: AppTextStyles.bodySmallRegular(
                color: textColor.withValues(alpha: 0.6),
              ),
            ),
            if ((widget.booking.customerName != null &&
                    widget.booking.customerName!.isNotEmpty) ||
                (widget.booking.customerPhone != null &&
                    widget.booking.customerPhone!.isNotEmpty)) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: textColor.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: textColor.withValues(alpha: 0.08),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.person_outline_rounded, size: 16, color: primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.booking.customerName ?? 'Customer',
                            style: AppTextStyles.bodySmallSemibold(
                              color: textColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (widget.booking.customerPhone != null &&
                              widget.booking.customerPhone!.isNotEmpty)
                            Text(
                              widget.booking.customerPhone!,
                              style: AppTextStyles.bodySmallRegular(
                                color: textColor.withValues(alpha: 0.65),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    if (widget.booking.customerPhone != null &&
                        widget.booking.customerPhone!.isNotEmpty)
                      IconButton(
                        tooltip: 'Copy phone',
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(6),
                        icon: Icon(Icons.call_rounded, size: 16, color: primary),
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: widget.booking.customerPhone!),
                          );
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Phone copied: ${widget.booking.customerPhone}',
                                  style: const TextStyle(color: Colors.white),
                                ),
                                backgroundColor: primary,
                              ),
                            );
                        },
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),

            // ── 1. Service Fee (Workmanship) ──────────────────────────────
            Text(
              'Service Fee (Workmanship)',
              style: AppTextStyles.bodySmallSemibold(color: textColor),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _laborController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: AppTextStyles.bodyMediumBold(color: textColor),
              decoration: InputDecoration(
                prefixText: '₦ ',
                prefixStyle: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w700,
                ),
                hintText: 'e.g. 15000',
                hintStyle: TextStyle(color: textColor.withValues(alpha: 0.3)),
                filled: true,
                fillColor: textColor.withValues(alpha: 0.06),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                errorText: _laborError,
              ),
            ),
            const SizedBox(height: 14),

            // ── 2. Optional Materials Advance Toggle ──────────────────────
            Material(
              color: _needsMaterialsAdvance
                  ? primary.withValues(alpha: 0.08)
                  : textColor.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() {
                  _needsMaterialsAdvance = !_needsMaterialsAdvance;
                  _materialsError = null;
                  _descError = null;
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _needsMaterialsAdvance
                          ? primary.withValues(alpha: 0.3)
                          : textColor.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.shopping_bag_outlined,
                        color: _needsMaterialsAdvance
                            ? primary
                            : textColor.withValues(alpha: 0.55),
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Include Materials Advance',
                              style: AppTextStyles.bodyMediumSemibold(
                                color: textColor,
                              ),
                            ),
                            Text(
                              'Materials cost is credited to you once customer pays',
                              style: AppTextStyles.bodySmallRegular(
                                color: textColor.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: _needsMaterialsAdvance,
                        activeTrackColor: primary,
                        onChanged: (v) => setState(() {
                          _needsMaterialsAdvance = v;
                          _materialsError = null;
                          _descError = null;
                        }),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── 3. Materials fields (when enabled) ────────────────────────
            if (_needsMaterialsAdvance) ...[
              const SizedBox(height: 14),
              Text(
                'Materials Cost',
                style: AppTextStyles.bodySmallSemibold(color: textColor),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _materialsController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: AppTextStyles.bodyMediumBold(color: textColor),
                decoration: InputDecoration(
                  prefixText: '₦ ',
                  prefixStyle: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w700,
                  ),
                  hintText: 'e.g. 10000',
                  hintStyle: TextStyle(color: textColor.withValues(alpha: 0.3)),
                  filled: true,
                  fillColor: textColor.withValues(alpha: 0.06),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  errorText: _materialsError,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Materials List',
                style: AppTextStyles.bodySmallSemibold(color: textColor),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _quickMaterialChips.map((chip) {
                  return ActionChip(
                    onPressed: () => _appendChip(chip),
                    backgroundColor: textColor.withValues(alpha: 0.06),
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    label: Text(
                      '+ $chip',
                      style: AppTextStyles.bodySmallMedium(
                        color: textColor.withValues(alpha: 0.8),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _materialsDescController,
                maxLines: 2,
                style: AppTextStyles.bodyMediumRegular(color: textColor),
                decoration: InputDecoration(
                  hintText: 'e.g. 2 PVC pipes, pipe gum, tap head',
                  hintStyle: TextStyle(color: textColor.withValues(alpha: 0.3)),
                  filled: true,
                  fillColor: textColor.withValues(alpha: 0.06),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  errorText: _descError,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Allow customer to supply materials themselves',
                      style: AppTextStyles.bodySmallRegular(
                        color: textColor.withValues(alpha: 0.68),
                      ),
                    ),
                  ),
                  Checkbox(
                    value: _allowCustomerMaterials,
                    activeColor: primary,
                    onChanged: (v) =>
                        setState(() => _allowCustomerMaterials = v ?? true),
                  ),
                ],
              ),
            ],

            // ── 4. Live Quote Summary ─────────────────────────────────────
            if (calc.totalAmount > 0) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.cyprus.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.cyprus.withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.shield_rounded,
                          size: 16,
                          color: AppColors.cyprus,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Payment Breakdown',
                          style: AppTextStyles.bodySmallBold(
                            color: AppColors.cyprus,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _PreviewRow(
                      label: 'Total Quote',
                      value: DepositPolicy.formatNaira(calc.totalAmount),
                      textColor: textColor,
                      isBold: true,
                    ),
                    if (calc.hasDeposit) ...[
                      const SizedBox(height: 6),
                      _PreviewRow(
                        label: 'Materials Advance (paid upfront)',
                        value: DepositPolicy.formatNaira(calc.depositAmount),
                        textColor: textColor,
                        valueColor: AppColors.success,
                      ),
                    ],
                    const SizedBox(height: 6),
                    _PreviewRow(
                      label: 'Escrow Balance (paid on completion)',
                      value: DepositPolicy.formatNaira(calc.balanceAmount),
                      textColor: textColor,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      calc.hasDeposit
                          ? 'Once the customer pays, the materials advance is credited immediately so you can purchase items and upload a receipt.'
                          : 'The customer funds the full amount into Escrow before you start — your service fee is guaranteed.',
                      style: AppTextStyles.bodySmallRegular(
                        color: textColor.withValues(alpha: 0.62),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (_apiError != null) ...[
              const SizedBox(height: 12),
              InlineErrorBanner(
                message: _apiError!,
                onDismiss: () => setState(() => _apiError = null),
              ),
            ],

            const SizedBox(height: 18),

            ActionButton(
              label: calc.totalAmount > 0
                  ? 'Send Quote · ${DepositPolicy.formatNaira(calc.totalAmount)}'
                  : 'Send Quote',
              icon: Icons.send_rounded,
              colorOverride: primary,
              isLoading: _loading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  final String label;
  final String value;
  final Color textColor;
  final Color? valueColor;
  final bool isBold;

  const _PreviewRow({
    required this.label,
    required this.value,
    required this.textColor,
    this.valueColor,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: isBold
                ? AppTextStyles.bodySmallSemibold(color: textColor)
                : AppTextStyles.bodySmallRegular(
                    color: textColor.withValues(alpha: 0.7),
                  ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: isBold
              ? AppTextStyles.bodyMediumBold(color: valueColor ?? textColor)
              : AppTextStyles.bodySmallBold(color: valueColor ?? textColor),
        ),
      ],
    );
  }
}
