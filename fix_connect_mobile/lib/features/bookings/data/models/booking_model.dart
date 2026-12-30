import 'package:fix_connect_mobile/core/constants/api_constants.dart';
import 'package:fix_connect_mobile/features/bookings/domain/deposit_policy.dart';
import 'package:flutter/material.dart';

/// Streamlined lifecycle states of a FixConnect booking with protected
/// materials deposit & escrow.
enum BookingStatus {
  /// Customer sent a request — awaiting artisan quote.
  pending,

  /// Artisan has sent an itemized price quote — awaiting customer acceptance.
  quoteSent,

  /// Artisan declined the request (terminal).
  declined,

  /// Customer accepted the quote — awaiting payment into Safe Escrow.
  confirmed,

  /// Customer cancelled before payment (terminal).
  cancelled,

  /// Customer paid 100% into Safe Escrow — materials deposit (if any) is
  /// immediately released to the artisan to buy items, while workmanship
  /// balance stays locked in escrow until job completion.
  inProgress,

  /// Artisan marked job done with proof photos — awaiting customer confirmation.
  pendingConfirmation,

  /// Customer confirmed — job complete, remaining escrow balance released.
  completed,

  /// Booking was reported and is under admin / Deposit Protection review.
  disputed,
}

/// Lifecycle of the upfront materials deposit portion of a booking.
enum DepositStatus {
  /// Standard 100% escrow job (no upfront materials deposit).
  none,

  /// Quote accepted; deposit will release automatically when customer pays.
  pending,

  /// Deposit immediately sent to the artisan's balance upon customer payment.
  released,

  /// Booking cancelled/refunded.
  refunded,

  /// Customer filed a FixConnect Deposit Protection claim on this deposit.
  protectionClaimed,
}

extension DepositStatusExtension on DepositStatus {
  String get label {
    switch (this) {
      case DepositStatus.none:
        return 'No Upfront Deposit';
      case DepositStatus.pending:
        return 'Releases When You Pay';
      case DepositStatus.released:
        return 'Sent to Worker for Materials';
      case DepositStatus.refunded:
        return 'Refunded to Customer';
      case DepositStatus.protectionClaimed:
        return 'Protection Claim Active';
    }
  }

  Color get color {
    switch (this) {
      case DepositStatus.none:
        return const Color(0xFF64748B);
      case DepositStatus.pending:
        return const Color(0xFF0EA5E9);
      case DepositStatus.released:
        return const Color(0xFF22C55E);
      case DepositStatus.refunded:
        return const Color(0xFF6366F1);
      case DepositStatus.protectionClaimed:
        return const Color(0xFFDC2626);
    }
  }
}

/// Status of a FixConnect Deposit Protection insurance claim.
enum ProtectionClaimStatus {
  none,
  underReview,
  approved,
  refunded,
  rejected,
}

extension ProtectionClaimStatusExtension on ProtectionClaimStatus {
  String get label {
    switch (this) {
      case ProtectionClaimStatus.none:
        return 'Active Protection';
      case ProtectionClaimStatus.underReview:
        return 'Claim Under Review';
      case ProtectionClaimStatus.approved:
        return 'Claim Approved';
      case ProtectionClaimStatus.refunded:
        return 'Deposit Refunded';
      case ProtectionClaimStatus.rejected:
        return 'Claim Closed';
    }
  }
}

extension BookingStatusExtension on BookingStatus {
  String get label {
    switch (this) {
      case BookingStatus.pending:
        return 'Waiting for Price';
      case BookingStatus.quoteSent:
        return 'Price Ready';
      case BookingStatus.declined:
        return 'Declined';
      case BookingStatus.confirmed:
        return 'Ready to Pay';
      case BookingStatus.cancelled:
        return 'Cancelled';
      case BookingStatus.inProgress:
        return 'Work in Progress';
      case BookingStatus.pendingConfirmation:
        return 'Confirm Job Done';
      case BookingStatus.completed:
        return 'Done';
      case BookingStatus.disputed:
        return 'Under Review';
    }
  }

  Color get color {
    switch (this) {
      case BookingStatus.pending:
        return const Color(0xFF004741);
      case BookingStatus.quoteSent:
        return const Color(0xFF8B5CF6);
      case BookingStatus.declined:
        return const Color(0xFFEF4444);
      case BookingStatus.confirmed:
        return const Color(0xFF22C55E);
      case BookingStatus.cancelled:
        return const Color(0xFFEF4444);
      case BookingStatus.inProgress:
        return const Color(0xFFFF9500);
      case BookingStatus.pendingConfirmation:
        return const Color(0xFFF59E0B);
      case BookingStatus.completed:
        return const Color(0xFF22C55E);
      case BookingStatus.disputed:
        return const Color(0xFFDC2626);
    }
  }

  IconData get icon {
    switch (this) {
      case BookingStatus.pending:
        return Icons.hourglass_top_rounded;
      case BookingStatus.quoteSent:
        return Icons.request_quote_rounded;
      case BookingStatus.declined:
        return Icons.cancel_rounded;
      case BookingStatus.confirmed:
        return Icons.check_circle_rounded;
      case BookingStatus.cancelled:
        return Icons.cancel_rounded;
      case BookingStatus.inProgress:
        return Icons.construction_rounded;
      case BookingStatus.pendingConfirmation:
        return Icons.hourglass_bottom_rounded;
      case BookingStatus.completed:
        return Icons.task_alt_rounded;
      case BookingStatus.disputed:
        return Icons.flag_rounded;
    }
  }

  /// Whether this status is a terminal state (no further transitions).
  bool get isTerminal =>
      this == BookingStatus.declined || this == BookingStatus.cancelled;

  /// Whether the customer still has an action to take.
  bool get awaitingCustomer =>
      this == BookingStatus.quoteSent ||
      this == BookingStatus.confirmed ||
      this == BookingStatus.pendingConfirmation;
}

class BookingModel {
  final String id;
  final String artisanId;
  final String artisanName;

  /// The artisan's profile specialty title (e.g. "Master Plumber").
  final String artisanSpecialty;

  /// The service category name the booking was made under (e.g. "Plumbing").
  final String service;

  /// The customer's free-text description of the job they need done.
  final String? serviceDescription;

  final String artisanInitials;
  final Color artisanBadgeColor;

  /// The artisan's phone number — populated on customer-side responses.
  final String? artisanPhone;

  /// The customer's full name — populated only on artisan-side responses.
  final String? customerName;

  /// Two uppercase initials derived from [customerName].
  final String? customerInitials;

  /// The customer's phone number — populated only on artisan-side responses.
  final String? customerPhone;

  final DateTime scheduledDate;
  final String timeSlot;
  final String address;
  final String totalPrice;

  /// Numeric total amount (labor + materials, or labor only if customer buys materials).
  final double? totalAmount;

  /// Workmanship / labor fee — ALWAYS locked in escrow until job completion.
  final double laborAmount;

  /// Itemized materials cost quoted by the artisan (0 if none).
  final double materialsAmount;

  /// Upfront materials deposit automatically released upon customer payment.
  final double depositAmount;

  /// Remaining escrow balance released only after customer confirms job done.
  final double balanceAmount;

  /// Percentage of total amount released as upfront materials deposit (0–50).
  final int depositPercent;

  /// Plain-language list of materials the artisan needs to buy.
  final String? materialsDescription;

  /// Whether the customer is allowed to opt to buy the materials themselves.
  final bool allowCustomerMaterials;

  /// Whether the customer opted to buy the materials themselves.
  final bool customerProvidesMaterials;

  /// Current status of the materials deposit milestone.
  final DepositStatus depositStatus;

  /// Timestamp when the materials deposit was credited to the artisan.
  final DateTime? depositReleasedAt;

  /// Optional deadline by which the artisan should upload a receipt photo.
  final DateTime? materialProofDeadline;

  /// Photos of purchased materials / receipts uploaded by the artisan after buying.
  final List<String> materialProofUrls;

  /// Optional note describing purchased materials / receipt details.
  final String? materialProofNote;

  /// Whether this booking is covered by FixConnect Safe-Pay & Deposit Protection.
  final bool escrowProtected;

  /// Status of any FixConnect Deposit Protection claim on this booking.
  final ProtectionClaimStatus protectionClaimStatus;

  /// Reason submitted with a Deposit Protection claim (if any).
  final String? protectionClaimReason;

  final BookingStatus status;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<String> imageUrls;
  final List<String> proofImageUrls;
  final String? completionNote;
  final String? statusReason;

  const BookingModel({
    required this.id,
    required this.artisanId,
    required this.artisanName,
    required this.artisanSpecialty,
    required this.service,
    this.serviceDescription,
    required this.artisanInitials,
    required this.artisanBadgeColor,
    this.artisanPhone,
    this.customerName,
    this.customerInitials,
    this.customerPhone,
    required this.scheduledDate,
    required this.timeSlot,
    required this.address,
    required this.totalPrice,
    this.totalAmount,
    this.laborAmount = 0,
    this.materialsAmount = 0,
    this.depositAmount = 0,
    this.balanceAmount = 0,
    this.depositPercent = 0,
    this.materialsDescription,
    this.allowCustomerMaterials = true,
    this.customerProvidesMaterials = false,
    this.depositStatus = DepositStatus.none,
    this.depositReleasedAt,
    this.materialProofDeadline,
    this.materialProofUrls = const [],
    this.materialProofNote,
    this.escrowProtected = true,
    this.protectionClaimStatus = ProtectionClaimStatus.none,
    this.protectionClaimReason,
    required this.status,
    this.notes,
    this.createdAt,
    this.updatedAt,
    this.imageUrls = const [],
    this.proofImageUrls = const [],
    this.completionNote,
    this.statusReason,
  });

  // ── Computed helpers ────────────────────────────────────────────────────────

  /// True when this booking includes a protected upfront materials deposit.
  bool get hasMaterialDeposit =>
      depositAmount > 0 && !customerProvidesMaterials;

  /// True when the quote has an itemized materials section.
  bool get hasMaterialsBreakdown => materialsAmount > 0;

  /// Formatted workmanship fee.
  String get formattedLabor => DepositPolicy.formatNaira(laborAmount);

  /// Formatted itemized materials cost.
  String get formattedMaterials => DepositPolicy.formatNaira(materialsAmount);

  /// Formatted upfront materials deposit.
  String get formattedDeposit => DepositPolicy.formatNaira(depositAmount);

  /// Formatted locked balance released upon job completion.
  String get formattedBalance => DepositPolicy.formatNaira(
    balanceAmount > 0 ? balanceAmount : (totalAmount ?? 0),
  );

  /// Amount remaining to be released on completion (equals total when no deposit).
  double get remainingEscrowAmount =>
      hasMaterialDeposit ? balanceAmount : (totalAmount ?? 0);

  /// True when the artisan received customer's materials money and still needs
  /// to upload a photo of the bought items / receipt afterwards.
  bool get needsMaterialProof =>
      hasMaterialDeposit &&
      depositStatus == DepositStatus.released &&
      materialProofUrls.isEmpty &&
      (status == BookingStatus.inProgress ||
          status == BookingStatus.pendingConfirmation);

  /// True when the customer can cancel directly (before payment/deposit release).
  bool get canCustomerCancelFree =>
      status == BookingStatus.pending ||
      status == BookingStatus.quoteSent ||
      status == BookingStatus.confirmed;

  /// True when the customer can file a report or FixConnect Deposit Protection claim.
  bool get canCustomerReport =>
      status == BookingStatus.inProgress ||
      status == BookingStatus.pendingConfirmation;

  /// Deadline for the current pending action (24h to quote, 24h to accept).
  DateTime? get responseDeadline {
    if (status == BookingStatus.pending) {
      return (createdAt ?? updatedAt)?.add(const Duration(hours: 24));
    }
    if (status == BookingStatus.quoteSent) {
      return (updatedAt ?? createdAt)?.add(const Duration(hours: 24));
    }
    return null;
  }

  BookingModel copyWith({
    String? totalPrice,
    double? totalAmount,
    double? laborAmount,
    double? materialsAmount,
    double? depositAmount,
    double? balanceAmount,
    int? depositPercent,
    String? materialsDescription,
    bool? allowCustomerMaterials,
    bool? customerProvidesMaterials,
    DepositStatus? depositStatus,
    DateTime? depositReleasedAt,
    DateTime? materialProofDeadline,
    List<String>? materialProofUrls,
    String? materialProofNote,
    bool? escrowProtected,
    ProtectionClaimStatus? protectionClaimStatus,
    String? protectionClaimReason,
    BookingStatus? status,
  }) {
    return BookingModel(
      id: id,
      artisanId: artisanId,
      artisanName: artisanName,
      artisanSpecialty: artisanSpecialty,
      service: service,
      serviceDescription: serviceDescription,
      artisanInitials: artisanInitials,
      artisanBadgeColor: artisanBadgeColor,
      artisanPhone: artisanPhone,
      customerName: customerName,
      customerInitials: customerInitials,
      customerPhone: customerPhone,
      scheduledDate: scheduledDate,
      timeSlot: timeSlot,
      address: address,
      totalPrice: totalPrice ?? this.totalPrice,
      totalAmount: totalAmount ?? this.totalAmount,
      laborAmount: laborAmount ?? this.laborAmount,
      materialsAmount: materialsAmount ?? this.materialsAmount,
      depositAmount: depositAmount ?? this.depositAmount,
      balanceAmount: balanceAmount ?? this.balanceAmount,
      depositPercent: depositPercent ?? this.depositPercent,
      materialsDescription: materialsDescription ?? this.materialsDescription,
      allowCustomerMaterials:
          allowCustomerMaterials ?? this.allowCustomerMaterials,
      customerProvidesMaterials:
          customerProvidesMaterials ?? this.customerProvidesMaterials,
      depositStatus: depositStatus ?? this.depositStatus,
      depositReleasedAt: depositReleasedAt ?? this.depositReleasedAt,
      materialProofDeadline:
          materialProofDeadline ?? this.materialProofDeadline,
      materialProofUrls: materialProofUrls ?? this.materialProofUrls,
      materialProofNote: materialProofNote ?? this.materialProofNote,
      escrowProtected: escrowProtected ?? this.escrowProtected,
      protectionClaimStatus:
          protectionClaimStatus ?? this.protectionClaimStatus,
      protectionClaimReason:
          protectionClaimReason ?? this.protectionClaimReason,
      status: status ?? this.status,
      notes: notes,
      createdAt: createdAt,
      updatedAt: updatedAt,
      imageUrls: imageUrls,
      proofImageUrls: proofImageUrls,
      completionNote: completionNote,
      statusReason: statusReason,
    );
  }

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    final artisanProfile =
        json['artisanProfile'] as Map<String, dynamic>? ?? {};
    final artisanUser = artisanProfile['user'] as Map<String, dynamic>? ?? {};
    final firstName = (artisanUser['firstName'] as String? ?? '').trim();
    final lastName = (artisanUser['lastName'] as String? ?? '').trim();
    final artisanName = '$firstName $lastName'.trim().isEmpty
        ? 'Artisan'
        : '$firstName $lastName'.trim();
    final initials =
        '${firstName.isNotEmpty ? firstName[0] : ''}${lastName.isNotEmpty ? lastName[0] : ''}'
            .toUpperCase();

    final artisanRaw = json['artisan'] as Map<String, dynamic>?;
    final artisanPhone = _cleanPhone(
      artisanUser['phone'] ??
          artisanUser['phoneNumber'] ??
          artisanProfile['phone'] ??
          artisanRaw?['phone'] ??
          json['artisanPhone'],
    );

    final customerRaw = json['customer'] as Map<String, dynamic>?;
    final cFirst = (customerRaw?['firstName'] as String? ?? '').trim();
    final cLast = (customerRaw?['lastName'] as String? ?? '').trim();
    final customerFullName = '$cFirst $cLast'.trim();
    final customerInitials =
        '${cFirst.isNotEmpty ? cFirst[0] : ''}${cLast.isNotEmpty ? cLast[0] : ''}'
            .toUpperCase();
    final customerPhone = _cleanPhone(
      customerRaw?['phone'] ??
          customerRaw?['phoneNumber'] ??
          json['customerPhone'],
    );

    final bookingCategory = json['category'] as Map<String, dynamic>?;
    final artisanSpecialty = artisanProfile['specialty'] as String? ?? '';
    final categoryName =
        bookingCategory?['name'] as String? ??
        ((artisanProfile['categories'] as List?)?.firstOrNull
                as Map<String, dynamic>?)?['category']?['name']
            as String? ??
        (artisanSpecialty.isNotEmpty ? artisanSpecialty : null) ??
        'Service';

    final statusStr = (json['status'] as String? ?? 'pending').toLowerCase();
    final status = _parseStatus(statusStr);

    final scheduledDate =
        DateTime.tryParse(json['scheduledDate'] as String? ?? '') ??
        DateTime.now();

    final badgeColors = [
      const Color(0xFF6366F1),
      const Color(0xFF22C55E),
      const Color(0xFFF59E0B),
      const Color(0xFFEC4899),
      const Color(0xFF0EA5E9),
    ];
    final colorIdx =
        (artisanProfile['id'] as String? ?? '').hashCode.abs() %
        badgeColors.length;

    // ── Financial breakdown (fully backwards-compatible) ──────────────────
    final rawTotal = _parseNum(json['totalAmount'] ?? json['quotedPrice']);
    final customerProvidesMaterials =
        json['customerProvidesMaterials'] as bool? ?? false;
    final parsedMaterials = _parseNum(json['materialsAmount']) ?? 0.0;
    final parsedLabor = _parseNum(json['laborAmount']) ??
        (rawTotal != null
            ? (rawTotal - (customerProvidesMaterials ? 0.0 : parsedMaterials))
                .clamp(0.0, rawTotal)
            : 0.0);
    final effectiveTotal = rawTotal ??
        ((parsedLabor + (customerProvidesMaterials ? 0.0 : parsedMaterials)) > 0
            ? parsedLabor + (customerProvidesMaterials ? 0.0 : parsedMaterials)
            : null);

    final parsedDeposit = customerProvidesMaterials
        ? 0.0
        : (_parseNum(json['depositAmount']) ?? 0.0);
    final parsedBalance = _parseNum(json['balanceAmount']) ??
        (effectiveTotal != null
            ? (effectiveTotal - parsedDeposit).clamp(0.0, effectiveTotal)
            : 0.0);
    final parsedDepositPercent = (json['depositPercent'] as num?)?.round() ??
        (effectiveTotal != null && effectiveTotal > 0 && parsedDeposit > 0
            ? ((parsedDeposit / effectiveTotal) * 100).round()
            : 0);

    final depositStatus = _parseDepositStatus(
      json['depositStatus'] as String?,
      hasDeposit: parsedDeposit > 0,
      bookingStatus: status,
    );

    final protectionClaimStatus = _parseProtectionClaimStatus(
      json['protectionClaimStatus'] as String?,
    );

    return BookingModel(
      id: json['id'] as String? ?? '',
      artisanId: artisanProfile['id'] as String? ?? '',
      artisanName: artisanName,
      artisanSpecialty: artisanSpecialty,
      artisanInitials: initials.isEmpty ? 'A' : initials,
      artisanBadgeColor: badgeColors[colorIdx],
      artisanPhone: artisanPhone,
      service: categoryName,
      serviceDescription: json['serviceDescription'] as String?,
      customerName: customerFullName.isEmpty ? null : customerFullName,
      customerInitials: customerInitials.isEmpty ? null : customerInitials,
      customerPhone: customerPhone,
      scheduledDate: scheduledDate,
      timeSlot: json['timeSlot'] as String? ?? '',
      address: json['address'] as String? ?? '',
      totalPrice: _formatPrice(effectiveTotal),
      totalAmount: effectiveTotal,
      laborAmount: parsedLabor,
      materialsAmount: parsedMaterials,
      depositAmount: parsedDeposit,
      balanceAmount: parsedBalance,
      depositPercent: parsedDepositPercent,
      materialsDescription: json['materialsDescription'] as String?,
      allowCustomerMaterials: json['allowCustomerMaterials'] as bool? ?? true,
      customerProvidesMaterials: customerProvidesMaterials,
      depositStatus: depositStatus,
      depositReleasedAt: DateTime.tryParse(
        json['depositReleasedAt'] as String? ?? '',
      ),
      materialProofDeadline: DateTime.tryParse(
        json['materialProofDeadline'] as String? ?? '',
      ),
      materialProofUrls: _parseUrls(json['materialProofUrls']),
      materialProofNote: json['materialProofNote'] as String?,
      escrowProtected: json['escrowProtected'] as bool? ?? true,
      protectionClaimStatus: protectionClaimStatus,
      protectionClaimReason: json['protectionClaimReason'] as String?,
      status: status,
      notes: json['notes'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
      imageUrls: _parseUrls(json['imageUrls']),
      proofImageUrls: _parseUrls(json['proofImageUrls']),
      completionNote: json['completionNote'] as String?,
      statusReason: json['statusReason'] as String?,
    );
  }

  static String? _cleanPhone(dynamic raw) {
    if (raw is! String) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static double? _parseNum(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw.toString());
  }

  static List<String> _parseUrls(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<String>()
        .map(ApiConstants.resolveUrl)
        .whereType<String>()
        .toList();
  }

  static String _formatPrice(dynamic raw) {
    if (raw == null) return 'Awaiting quote';
    final num value = raw is num ? raw : num.tryParse(raw.toString()) ?? 0;
    return DepositPolicy.formatNaira(value);
  }

  static BookingStatus _parseStatus(String raw) {
    switch (raw) {
      case 'quote_sent':
      case 'quotesent':
        return BookingStatus.quoteSent;
      case 'declined':
        return BookingStatus.declined;
      case 'confirmed':
        return BookingStatus.confirmed;
      case 'cancelled':
        return BookingStatus.cancelled;
      case 'in_progress':
      case 'inprogress':
      case 'held':
      case 'escrow_funded':
      case 'escrowfunded':
      case 'deposit_released':
        return BookingStatus.inProgress;
      case 'pending_confirmation':
      case 'pendingconfirmation':
      case 'pending_confirm':
        return BookingStatus.pendingConfirmation;
      case 'completed':
        return BookingStatus.completed;
      case 'disputed':
        return BookingStatus.disputed;
      default:
        return BookingStatus.pending;
    }
  }

  static DepositStatus _parseDepositStatus(
    String? raw, {
    required bool hasDeposit,
    required BookingStatus bookingStatus,
  }) {
    final normalized = (raw ?? '').toLowerCase();
    switch (normalized) {
      case 'pending':
      case 'locked':
      case 'pending_release':
        return DepositStatus.pending;
      case 'released':
      case 'paid':
        return DepositStatus.released;
      case 'refunded':
        return DepositStatus.refunded;
      case 'protection_claimed':
      case 'claimed':
      case 'disputed':
        return DepositStatus.protectionClaimed;
      case 'none':
        return DepositStatus.none;
    }

    if (!hasDeposit) return DepositStatus.none;
    if (bookingStatus == BookingStatus.cancelled) return DepositStatus.refunded;
    if (bookingStatus == BookingStatus.inProgress ||
        bookingStatus == BookingStatus.pendingConfirmation ||
        bookingStatus == BookingStatus.completed) {
      return DepositStatus.released;
    }
    return DepositStatus.pending;
  }

  static ProtectionClaimStatus _parseProtectionClaimStatus(String? raw) {
    switch ((raw ?? '').toLowerCase()) {
      case 'under_review':
      case 'pending':
        return ProtectionClaimStatus.underReview;
      case 'approved':
        return ProtectionClaimStatus.approved;
      case 'refunded':
        return ProtectionClaimStatus.refunded;
      case 'rejected':
      case 'closed':
        return ProtectionClaimStatus.rejected;
      default:
        return ProtectionClaimStatus.none;
    }
  }
}
