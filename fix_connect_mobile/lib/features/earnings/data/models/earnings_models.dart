/// Server-computed earnings summary from `GET /artisans/earnings`.
class ArtisanEarnings {
  final double availableBalance;
  final double totalEarned;
  final double pendingEscrow;
  final double releasedDeposits;

  const ArtisanEarnings({
    required this.availableBalance,
    required this.totalEarned,
    required this.pendingEscrow,
    this.releasedDeposits = 0,
  });

  factory ArtisanEarnings.fromJson(Map<String, dynamic> json) =>
      ArtisanEarnings(
        availableBalance: (json['availableBalance'] as num?)?.toDouble() ?? 0,
        totalEarned: (json['totalEarned'] as num?)?.toDouble() ?? 0,
        pendingEscrow: (json['pendingEscrow'] as num?)?.toDouble() ?? 0,
        releasedDeposits: (json['releasedDeposits'] as num?)?.toDouble() ?? 0,
      );
}

/// Saved payout bank account from `GET/PUT /artisans/payout-account`.
class PayoutBankAccount {
  final String? id;
  final String bankName;
  final String? bankCode;
  final String accountNumber;
  final String accountName;
  final bool isVerified;

  const PayoutBankAccount({
    this.id,
    required this.bankName,
    this.bankCode,
    required this.accountNumber,
    required this.accountName,
    this.isVerified = false,
  });

  bool get isConfigured =>
      bankName.isNotEmpty && accountNumber.isNotEmpty && accountName.isNotEmpty;

  factory PayoutBankAccount.fromJson(Map<String, dynamic> json) =>
      PayoutBankAccount(
        id: json['id'] as String?,
        bankName: json['bankName'] as String? ?? '',
        bankCode: json['bankCode'] as String?,
        accountNumber: json['accountNumber'] as String? ?? '',
        accountName: json['accountName'] as String? ?? '',
        isVerified: json['isVerified'] as bool? ?? false,
      );
}

/// Withdrawal record from `GET/POST /artisans/withdrawals`.
class WithdrawalRecord {
  final String id;
  final double amount;
  final String bankName;
  final String accountNumber;
  final String status;
  final DateTime createdAt;

  const WithdrawalRecord({
    required this.id,
    required this.amount,
    required this.bankName,
    required this.accountNumber,
    required this.status,
    required this.createdAt,
  });

  factory WithdrawalRecord.fromJson(Map<String, dynamic> json) =>
      WithdrawalRecord(
        id: json['id'] as String? ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
        bankName: json['bankName'] as String? ?? '',
        accountNumber: json['accountNumber'] as String? ?? '',
        status: (json['status'] as String? ?? 'PENDING').toUpperCase(),
        createdAt:
            DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
