import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class HelpSupportPage extends StatefulWidget {
  const HelpSupportPage({super.key});

  @override
  State<HelpSupportPage> createState() => _HelpSupportPageState();
}

class _HelpSupportPageState extends State<HelpSupportPage> {
  String _searchQuery = '';
  int? _expandedIndex;

  static const _faqs = <_Faq>[
    // Getting Started
    _Faq(
      'Getting Started',
      'How do I find an artisan?',
      'Use the search bar on the home screen, browse service categories, or tap the location selector to prioritize verified artisans in your area.',
    ),
    _Faq(
      'Getting Started',
      'Are artisans on FixConnect verified?',
      'Yes. Artisans must verify their email and complete identity verification (government ID and selfie review) before they appear to customers.',
    ),
    _Faq(
      'Getting Started',
      'How do I know if an artisan is available?',
      "Each artisan profile shows their weekly availability schedule, today's open hours, and whether they are currently online.",
    ),
    // Bookings
    _Faq(
      'Bookings',
      'How does booking and quoting work?',
      "Open an artisan profile and tap 'Book Now' to describe the job, upload photos, and pick your date, time, and address. The artisan will review your request and send a price quote for you to accept.",
    ),
    _Faq(
      'Bookings',
      'How do I cancel or report an issue with a booking?',
      "Open the booking from My Bookings and tap 'Cancel Booking' before work begins. Once a job is in progress, you can tap 'Report Worker' to freeze escrow and alert our support team.",
    ),
    _Faq(
      'Bookings',
      'Can I book the same artisan more than once?',
      'Yes. You can create a new booking with an artisan at any time, even if you already have another active job with them.',
    ),
    // Payments & Escrow
    _Faq(
      'Payments & Escrow',
      'What payment methods are accepted?',
      'You can pay securely in-app using debit/credit cards, bank transfers, or USSD via our payment partners (Paystack and Flutterwave).',
    ),
    _Faq(
      'Payments & Escrow',
      'How does escrow payment protection work?',
      'When you accept a quote and pay, your funds are held safely in escrow while the artisan completes the job. Once the artisan uploads proof-of-work photos and marks the job complete, you have 24 hours to inspect the work and release payment.',
    ),
    _Faq(
      'Payments & Escrow',
      'How do disputes and refunds work?',
      "If the work is incomplete or unsatisfactory, tap 'Raise a Dispute' on the Confirm Job Done screen within 24 hours (or 'Report Worker' while in progress). Escrowed funds remain frozen while our team reviews the evidence.",
    ),
    // For Artisans
    _Faq(
      'For Artisans',
      'Why am I not visible to customers yet?',
      'Make sure your email is verified, your artisan profile is set up, and your KYC verification (ID and selfie) has been approved under Profile -> Verification.',
    ),
    _Faq(
      'For Artisans',
      'When do I get paid for a completed job?',
      'After you upload proof-of-work photos and mark a job complete, payout is released to your registered bank account (minus platform commission) as soon as the customer confirms or after the 24-hour confirmation window passes.',
    ),
    // Account
    _Faq(
      'Account',
      'How do I update my profile or password?',
      'Go to Profile -> Edit Profile to update your personal details, or Settings -> Security -> Change Password to reset your password via email OTP.',
    ),
    _Faq(
      'Account',
      'How do I delete my account?',
      'Go to Profile -> Settings -> Delete Account, enter your password to confirm, and your account and personal data will be permanently deleted. Active escrow bookings or open disputes must be resolved first. You can also email support@fixconnect.ng for assistance.',
    ),
  ];

  List<_Faq> get _filtered {
    if (_searchQuery.isEmpty) return _faqs;
    final q = _searchQuery.toLowerCase();
    return _faqs
        .where(
          (f) =>
              f.question.toLowerCase().contains(q) ||
              f.answer.toLowerCase().contains(q) ||
              f.category.toLowerCase().contains(q),
        )
        .toList();
  }

  List<String> get _categories =>
      _filtered.map((f) => f.category).toSet().toList();

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final textColor = context.textColor;
    final bgColor = context.bgColor;
    final surfaceColor = context.surfaceColor;
    final primary = context.primary;
    final filtered = _filtered;
    final categories = _categories;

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
            'Help & Support',
            style: AppTextStyles.header4Bold(color: textColor),
          ),
          centerTitle: true,
        ),
        body: ListView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).padding.bottom + 24,
          ),
          children: [
            // ── Search bar ───────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.custom16,
                AppSpacing.custom8,
                AppSpacing.custom16,
                AppSpacing.custom16,
              ),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: TextField(
                  onChanged: (v) => setState(() {
                    _searchQuery = v;
                    _expandedIndex = null;
                  }),
                  style: AppTextStyles.bodyMediumRegular(color: textColor),
                  cursorColor: primary,
                  decoration: InputDecoration(
                    hintText: 'Search help articles…',
                    hintStyle: AppTextStyles.bodyMediumRegular(
                      color: textColor.withValues(alpha: 0.4),
                    ),
                    prefixIcon: Icon(Icons.search, color: primary, size: 20),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),

            // ── Empty state ──────────────────────────────────────────────
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.search_off_rounded,
                      size: 48,
                      color: primary.withValues(alpha: 0.3),
                    ),
                    AppGaps.h10,
                    Text(
                      'No results for "$_searchQuery"',
                      style: AppTextStyles.bodyMediumRegular(
                        color: textColor.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              )
            else
              // ── FAQ sections ──────────────────────────────────────────
              ...categories.map((cat) {
                final items = filtered.where((f) => f.category == cat).toList();
                final startIdx = filtered.indexOf(items.first);
                return Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.custom16,
                    0,
                    AppSpacing.custom16,
                    AppSpacing.custom16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(bottom: AppSpacing.custom8),
                        child: Text(
                          cat,
                          style: AppTextStyles.bodySmallSemibold(
                            color: textColor.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: List.generate(items.length, (i) {
                            final globalIdx = startIdx + i;
                            final isExpanded = _expandedIndex == globalIdx;
                            final isLast = i == items.length - 1;
                            return _FaqTile(
                              faq: items[i],
                              isExpanded: isExpanded,
                              isLast: isLast,
                              textColor: textColor,
                              primary: primary,
                              onTap: () => setState(
                                () => _expandedIndex = isExpanded
                                    ? null
                                    : globalIdx,
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                );
              }),

            // ── Contact card ─────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.custom16),
              child: Container(
                padding: EdgeInsets.all(AppSpacing.custom20),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: primary.withValues(alpha: 0.15)),
                ),
                child: Column(
                  children: [
                    Icon(Icons.support_agent_rounded, color: primary, size: 32),
                    AppGaps.h10,
                    Text(
                      'Still need help?',
                      style: AppTextStyles.bodyLargeBold(color: textColor),
                    ),
                    AppGaps.h4,
                    Text(
                      'Our team is available Mon to Sat, 8 AM to 8 PM.',
                      style: AppTextStyles.bodySmallRegular(
                        color: textColor.withValues(alpha: 0.6),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    _ContactBtn(
                      icon: Icons.mail_outline_rounded,
                      label: 'support@fixconnect.ng',
                      primary: primary,
                      filled: true,
                      onTap: () {
                        Clipboard.setData(
                          const ClipboardData(text: 'support@fixconnect.ng'),
                        );
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: const Text(
                                'Support email copied to clipboard',
                                style: TextStyle(color: Colors.white),
                              ),
                              backgroundColor: primary,
                            ),
                          );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Data class ────────────────────────────────────────────────────────────────
class _Faq {
  final String category;
  final String question;
  final String answer;

  const _Faq(this.category, this.question, this.answer);
}

// ── FAQ tile with expand/collapse ─────────────────────────────────────────────
class _FaqTile extends StatelessWidget {
  final _Faq faq;
  final bool isExpanded;
  final bool isLast;
  final Color textColor, primary;
  final VoidCallback onTap;

  const _FaqTile({
    required this.faq,
    required this.isExpanded,
    required this.isLast,
    required this.textColor,
    required this.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: isLast
              ? const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                )
              : BorderRadius.zero,
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.custom16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    faq.question,
                    style: isExpanded
                        ? AppTextStyles.bodyMediumBold(color: primary)
                        : AppTextStyles.bodyMediumMedium(color: textColor),
                  ),
                ),
                SizedBox(width: AppSpacing.custom8),
                AnimatedRotation(
                  turns: isExpanded ? 0.25 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: isExpanded
                        ? primary
                        : textColor.withValues(alpha: 0.4),
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.custom16,
              0,
              AppSpacing.custom16,
              AppSpacing.custom16,
            ),
            child: Text(
              faq.answer,
              style: AppTextStyles.bodySmallRegular(
                color: textColor.withValues(alpha: 0.7),
              ).copyWith(height: 1.6),
            ),
          ),
          crossFadeState: isExpanded
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 200),
        ),
        if (!isLast)
          Padding(
            padding: EdgeInsets.only(left: AppSpacing.custom16),
            child: Divider(height: 1, color: textColor.withValues(alpha: 0.08)),
          ),
      ],
    );
  }
}

// ── Contact button ────────────────────────────────────────────────────────────
class _ContactBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color primary;
  final bool filled;
  final VoidCallback onTap;

  const _ContactBtn({
    required this.icon,
    required this.label,
    required this.primary,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = context.textColor;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: filled ? primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: filled
              ? null
              : Border.all(color: textColor.withValues(alpha: 0.15)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: filled ? Theme.of(context).colorScheme.surface : textColor,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppTextStyles.bodySmallSemibold(
                color: filled
                    ? Theme.of(context).colorScheme.surface
                    : textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
