/// FixConnect Protected Materials Advance & Escrow calculation helpers.
///
/// Simple, transparent rules (enforced authoritatively on the backend):
/// 1. Only KYC-verified artisans appear on FixConnect.
/// 2. Service Fee (workmanship) MUST be > 0 and ALWAYS stays 100% locked in
///    Escrow until job completion (or 24h auto-release).
/// 3. Optional Materials Advance = the itemized Materials Cost. When the
///    customer pays, the Materials Advance is credited immediately to the
///    artisan so they buy materials with the customer's funds and upload a
///    receipt photo afterwards.
/// 4. Customers can also opt to provide the listed materials themselves and
///    pay only the Service Fee into 100% Escrow.
class DepositQuoteCalculation {
  final double laborAmount;
  final double materialsAmount;
  final double totalAmount;
  final double depositAmount;
  final double balanceAmount;
  final int depositPercent;

  const DepositQuoteCalculation({
    required this.laborAmount,
    required this.materialsAmount,
    required this.totalAmount,
    required this.depositAmount,
    required this.balanceAmount,
    required this.depositPercent,
  });

  bool get hasDeposit => depositAmount > 0;
}

class DepositPolicy {
  DepositPolicy._();

  /// Calculates the Materials Advance and locked Escrow Balance for a quote.
  ///
  /// When [requiresMaterialDeposit] is false or [materialsAmount] <= 0,
  /// [depositAmount] is 0 and 100% of [totalAmount] stays locked until done.
  static DepositQuoteCalculation calculate({
    required double laborAmount,
    required double materialsAmount,
    required bool requiresMaterialDeposit,
  }) {
    final safeLabor = laborAmount < 0 ? 0.0 : laborAmount;
    final safeMaterials = materialsAmount < 0 ? 0.0 : materialsAmount;
    final total = safeLabor + safeMaterials;

    if (!requiresMaterialDeposit || safeMaterials <= 0 || safeLabor <= 0) {
      return DepositQuoteCalculation(
        laborAmount: safeLabor,
        materialsAmount: safeMaterials,
        totalAmount: total,
        depositAmount: 0,
        balanceAmount: total,
        depositPercent: 0,
      );
    }

    final deposit = safeMaterials;
    final balance = safeLabor;
    final percent = total > 0 ? ((deposit / total) * 100).round() : 0;

    return DepositQuoteCalculation(
      laborAmount: safeLabor,
      materialsAmount: safeMaterials,
      totalAmount: total,
      depositAmount: deposit,
      balanceAmount: balance,
      depositPercent: percent,
    );
  }

  /// Formats a Naira figure with comma separators (e.g. 12500 → "₦12,500").
  static String formatNaira(num amount) {
    final rounded = amount.round();
    final isNegative = rounded < 0;
    final digits = rounded.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
      buf.write(digits[i]);
    }
    return isNegative ? '-₦$buf' : '₦$buf';
  }
}
