import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TermsPrivacyPage extends StatelessWidget {
  const TermsPrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final textColor = context.textColor;
    final bgColor = context.bgColor;
    final surfaceColor = context.surfaceColor;
    final primary = context.primary;

    return DefaultTabController(
      length: 2,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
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
              'Terms & Privacy',
              style: AppTextStyles.header4Bold(color: textColor),
            ),
            centerTitle: true,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(52),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.custom16,
                  0,
                  AppSpacing.custom16,
                  AppSpacing.custom8,
                ),
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TabBar(
                    indicator: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    labelColor: isDark ? Colors.black : Colors.white,
                    unselectedLabelColor: textColor.withValues(alpha: 0.55),
                    labelStyle: AppTextStyles.bodySmallSemibold(),
                    unselectedLabelStyle: AppTextStyles.bodySmallRegular(),
                    tabs: const [
                      Tab(text: 'Terms of Service'),
                      Tab(text: 'Privacy Policy'),
                    ],
                  ),
                ),
              ),
            ),
          ),
          body: TabBarView(
            children: [
              _TermsTab(textColor: textColor, primary: primary),
              _PrivacyTab(textColor: textColor, primary: primary),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Terms of Service tab ──────────────────────────────────────────────────────
class _TermsTab extends StatelessWidget {
  final Color textColor, primary;

  const _TermsTab({required this.textColor, required this.primary});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.custom16,
        AppSpacing.custom16,
        AppSpacing.custom16,
        MediaQuery.of(context).padding.bottom + AppSpacing.custom24,
      ),
      children: [
        Text(
          'Last updated: 11 December 2026',
          style: AppTextStyles.bodySmallRegular(
            color: textColor.withValues(alpha: 0.45),
          ),
        ),
        AppGaps.h16,
        _LegalSection(
          title: '1. Acceptance of Terms & Eligibility',
          body:
              'By accessing, browsing, or creating an account on FixConnect or FixConnect Pro (collectively, "FixConnect" or the "Platform"), you agree to be legally bound by these Terms of Service. These Terms apply to all users, including Customers, Artisans, and guests. You must be at least 18 years old and legally capable of entering binding contracts to use the Platform. If you do not agree to these Terms, do not access or use FixConnect.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '2. Marketplace Role & Independent Contractors',
          body:
              'FixConnect operates strictly as a neutral technology marketplace that connects Customers seeking local services with independent Artisans. Artisans are independent third-party contractors and are not employees, agents, partners, joint venturers, or representatives of FixConnect. FixConnect does not supervise, direct, or control an Artisan\'s work, pricing, tools, schedule, methods, or safety practices. Any service contract formed for a booking is strictly between the Customer and the Artisan.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '3. No Warranty on Services & KYC Disclaimer',
          body:
              'FixConnect does not guarantee the quality, safety, legality, suitability, or timeliness of any work performed by Artisans, nor the accuracy of user profiles or listings. While FixConnect may conduct identity verification (KYC) checks by reviewing submitted identification and selfie photos, such verification reflects only a point-in-time document check and is not an endorsement, background guarantee, or warranty of an Artisan\'s future conduct, licensing, or workmanship.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '4. User Accounts & Verification',
          body:
              'You must provide accurate, complete, and current information during registration and keep your account details up to date. Email verification and one-time passcodes (OTPs) are required to activate and protect your account. You are solely responsible for all activity occurring under your account and for safeguarding your password and device access. FixConnect is not liable for any loss resulting from unauthorized account use.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '5. Customer Obligations',
          body:
              'Customers agree to: (a) provide truthful, accurate descriptions and photos of the requested job; (b) ensure a safe, lawful, and hazard-free working environment for the Artisan; (c) make timely escrow payments for accepted quotes; (d) inspect completed work promptly; and (e) refrain from abusive, discriminatory, or unsafe conduct.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '6. Artisan Obligations & Compliance',
          body:
              'Artisans agree to: (a) maintain all skills, trade qualifications, permits, licenses, and insurance required by law for the services they offer; (b) provide honest price quotes and perform work with reasonable skill and care; (c) upload accurate proof-of-work photos upon completing a job; (d) comply with all applicable tax, labor, and regulatory obligations as independent contractors; and (e) maintain valid, accurate payout bank account details.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '7. Bookings, Escrow Payments, Fees & Auto-Release',
          body:
              'Payments are processed through authorized third-party payment gateways (such as Paystack and Flutterwave) and held in escrow until job completion. FixConnect deducts an applicable platform service commission from completed bookings prior to disbursing payouts to the Artisan\'s verified bank account. Once an Artisan marks a job as complete with proof of work, the Customer has 24 hours to confirm completion or raise a dispute. If no dispute is raised within 24 hours, escrowed funds may be automatically released to the Artisan. Initiating fraudulent chargebacks or payment reversals may result in immediate account termination and recovery action.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '8. Cancellations, Disputes & Non-Circumvention',
          body:
              'Bookings may be cancelled in accordance with in-app status rules prior to job commencement. When a dispute is raised, FixConnect may temporarily freeze escrowed funds and review submitted evidence to make an administrative determination regarding the escrowed amount. FixConnect\'s dispute decision is limited to the release or refund of held escrow funds and does not waive either party\'s legal rights against the other. Users must not circumvent the Platform by soliciting, booking, or paying off-platform to avoid platform fees; circumvention may result in immediate termination and forfeiture of all platform protections.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '9. Reviews, Content & Intellectual Property',
          body:
              'Reviews must be honest and based on actual completed bookings. FixConnect reserves the right to moderate or remove any review or content that is fraudulent, defamatory, harassing, or misleading. All Platform software, branding, logos, designs, and text belong exclusively to FixConnect. By uploading profile photos, work samples, job images, or reviews, you grant FixConnect a non-exclusive, royalty-free license to host, display, and use that content to operate and promote the Platform.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '10. Indemnification',
          body:
              'To the fullest extent permitted by law, you agree to indemnify, defend, and hold harmless FixConnect, its owners, founders, officers, employees, and affiliates from and against any and all claims, demands, damages, injuries, property losses, liabilities, taxes, fines, and legal fees arising out of or related to: (a) your use or misuse of the Platform; (b) any service requested, performed, or failed to be performed; (c) any injury to persons or damage to property occurring during a booking; or (d) your breach of these Terms or violation of applicable law.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '11. Disclaimer of Warranties & Limitation of Liability',
          body:
              'THE PLATFORM IS PROVIDED ON AN "AS IS" AND "AS AVAILABLE" BASIS WITHOUT WARRANTIES OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, OR UNINTERRUPTED AVAILABILITY. TO THE MAXIMUM EXTENT PERMITTED BY LAW, FIXCONNECT SHALL NOT BE LIABLE FOR ANY INDIRECT, INCIDENTAL, SPECIAL, CONSEQUENTIAL, EXEMPLARY, OR PUNITIVE DAMAGES, INCLUDING PERSONAL INJURY, PROPERTY DAMAGE, THEFT, LOST PROFITS, OR DATA LOSS ARISING FROM YOUR USE OF THE PLATFORM OR ANY INTERACTION BETWEEN CUSTOMERS AND ARTISANS. IN ALL CASES, FIXCONNECT\'S TOTAL AGGREGATE LIABILITY FOR ANY CLAIM SHALL NOT EXCEED THE GREATER OF THE PLATFORM COMMISSION ACTUALLY EARNED BY FIXCONNECT ON THE SPECIFIC BOOKING GIVING RISE TO THE CLAIM OR NGN 10,000.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '12. Suspension, Termination & Force Majeure',
          body:
              'FixConnect may suspend or permanently terminate any account, remove listings, or withhold payouts where fraud, safety risks, policy violations, or legal compliance issues are suspected. FixConnect is not liable for delays or failures caused by events beyond its reasonable control, including network outages, power failures, banking or payment processor downtime, strikes, or acts of God.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '13. Changes, Severability & Governing Law',
          body:
              'FixConnect may update these Terms at any time by posting the revised version in the app or notifying users by email. Continued use after updates constitutes acceptance. If any provision is held invalid, the remaining provisions remain in full force. These Terms are governed by the laws of the Federal Republic of Nigeria, and any dispute shall be resolved exclusively through binding arbitration in Lagos State, Nigeria.',
          textColor: textColor,
          primary: primary,
        ),
        _ContactNote(
          textColor: textColor,
          primary: primary,
          email: 'legal@fixconnect.ng',
        ),
      ],
    );
  }
}

// ── Privacy Policy tab ────────────────────────────────────────────────────────
class _PrivacyTab extends StatelessWidget {
  final Color textColor, primary;

  const _PrivacyTab({required this.textColor, required this.primary});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.custom16,
        AppSpacing.custom16,
        AppSpacing.custom16,
        MediaQuery.of(context).padding.bottom + AppSpacing.custom24,
      ),
      children: [
        Text(
          'Last updated: 11 December 2026',
          style: AppTextStyles.bodySmallRegular(
            color: textColor.withValues(alpha: 0.45),
          ),
        ),
        AppGaps.h16,
        _LegalSection(
          title: '1. Scope & Data Controller',
          body:
              'This Privacy Policy explains how FixConnect collects, uses, stores, and shares personal data across both the FixConnect Customer app and the FixConnect Pro Artisan app, in compliance with the Nigeria Data Protection Act (NDPA) and applicable data protection laws.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '2. Information We Collect',
          body:
              'We collect: (a) Account and Profile Information (name, email address, phone number, city/location, saved addresses, and profile photo); (b) Artisan Verification and Payout Information (government-issued ID images, selfie photos submitted for KYC, trade categories, work-sample photos, and bank account details); (c) Booking and Transaction Information (job descriptions, booking photos, proof-of-work completion photos, quotes, payment references, reviews, and dispute records); and (d) Device and Technical Data (device model, operating system, push notification tokens, IP address, and diagnostic logs).',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '3. How We Use Your Information',
          body:
              'We process your data to: (a) create and secure accounts via email OTP verification; (b) match Customers with nearby verified Artisans; (c) manage bookings, quotes, escrow payments, and Artisan payouts; (d) verify Artisan identities and prevent fraud, chargebacks, or platform abuse; (e) send transactional push notifications and service alerts; (f) review and resolve disputes; and (g) comply with legal, tax, and regulatory obligations.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '4. How We Share Information',
          body:
              'We share necessary booking details (such as name, phone number, service address, and job photos) between matched Customers and Artisans to fulfill bookings. We also share data with trusted third-party processors strictly as needed to operate the Platform, including payment processors (Paystack and Flutterwave), push notification and cloud infrastructure providers (such as Firebase), and email delivery services. We may disclose information to law enforcement, regulators, or courts when required by law or to protect safety and legal rights. We never sell your personal data.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '5. Payment & Data Security',
          body:
              'Payment card and bank checkout details are processed directly by PCI-DSS compliant third-party payment gateways and are never stored on FixConnect servers. We use industry-standard encryption in transit, hashed passwords and OTPs, secure token storage, and access controls to protect your data. However, no electronic transmission or storage system is 100% secure, and you are responsible for keeping your login credentials confidential.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '6. Data Retention',
          body:
              'We retain your personal data for as long as your account remains active or as necessary to provide services. Booking, payment, payout, KYC verification, and dispute records may be retained for up to 6 years (or longer where required by tax, anti-fraud, or financial regulations) even after an account is closed. When an account is deleted, non-exempt personal profile data is purged or anonymized within 30 days.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '7. Your Rights',
          body:
              'Subject to applicable law, you have the right to request access to, correction of, or deletion of your personal data, or to withdraw consent where processing is based on consent. Certain records (such as completed financial transactions, KYC audit logs, or active dispute files) may be retained where legally required. To exercise these rights, contact our privacy team.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '8. Children\'s Privacy',
          body:
              'FixConnect is strictly intended for individuals aged 18 and above. We do not knowingly collect personal data from minors. If you believe a minor has provided personal data, please contact us immediately so we can delete it.',
          textColor: textColor,
          primary: primary,
        ),
        _LegalSection(
          title: '9. Policy Updates',
          body:
              'We may update this Privacy Policy periodically to reflect legal, operational, or technical changes. Material updates will be communicated via the app or email. Continued use of FixConnect after an update constitutes acceptance of the revised policy.',
          textColor: textColor,
          primary: primary,
        ),
        _ContactNote(
          textColor: textColor,
          primary: primary,
          email: 'privacy@fixconnect.ng',
        ),
      ],
    );
  }
}

// ── Shared widgets ────────────────────────────────────────────────────────────
class _LegalSection extends StatelessWidget {
  final String title, body;
  final Color textColor, primary;

  const _LegalSection({
    required this.title,
    required this.body,
    required this.textColor,
    required this.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 3,
                height: 16,
                decoration: BoxDecoration(
                  color: primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.bodyMediumBold(color: textColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: AppTextStyles.bodySmallRegular(
              color: textColor.withValues(alpha: 0.7),
            ).copyWith(height: 1.65),
          ),
        ],
      ),
    );
  }
}

class _ContactNote extends StatelessWidget {
  final Color textColor, primary;
  final String email;

  const _ContactNote({
    required this.textColor,
    required this.primary,
    required this.email,
  });

  @override
  Widget build(BuildContext context) {
    final surfaceColor = context.surfaceColor;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: EdgeInsets.all(AppSpacing.custom16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.mail_outline_rounded, color: primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Questions or concerns?',
                  style: AppTextStyles.bodySmallSemibold(color: textColor),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  style: AppTextStyles.bodySmallRegular(color: primary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
