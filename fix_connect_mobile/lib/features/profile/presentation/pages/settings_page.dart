import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/app/theme/theme_cubit.dart';
import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/core/errors/exceptions.dart';
import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/core/widgets/inline_error_banner.dart';
import 'package:fix_connect_mobile/core/widgets/sheet_handle.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/section_header.dart';
import 'package:fix_connect_mobile/features/home/utils/artisan_location_helper.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/cubit/auth_cubit.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/data/services/google_auth_service.dart';
import 'package:fix_connect_mobile/features/profile/domain/repositories/profile_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// ─────────────────────────────────────────────────────────────────────────────
// SettingsPage
// App-wide preferences: appearance, security, about, and account deletion.
// ─────────────────────────────────────────────────────────────────────────────
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    this.profileRepository,
    this.googleAuthService,
  });

  /// Optional override for testing; defaults to [sl<ProfileRepository>()].
  final ProfileRepository? profileRepository;

  /// Optional override for testing; defaults to [sl<GoogleAuthService>()].
  final GoogleAuthService? googleAuthService;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  Future<void> _openDeleteAccountSheet({required bool hasPassword}) async {
    final repo = widget.profileRepository ?? sl<ProfileRepository>();
    final googleService =
        widget.googleAuthService ??
        (sl.isRegistered<GoogleAuthService>() ? sl<GoogleAuthService>() : null);
    final deleted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _DeleteAccountSheet(
        repository: repo,
        hasPassword: hasPassword,
        googleAuthService: googleService,
      ),
    );
    if (deleted == true && mounted) {
      ArtisanLocationHelper.selectedLocation = null;
      await googleService?.signOut();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text(
              'Your account has been permanently deleted.',
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: AppColors.cyprus,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      context.read<AuthCubit>().logOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final subTextColor = isDark ? AppColors.grey500 : AppColors.grey600;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final bgColor = isDark
        ? AppColors.darkBackground
        : AppColors.lightBackground;
    final themeMode = context.watch<ThemeCubit>().state;
    final darkModeOn = themeMode == ThemeMode.dark;
    final authState = context.watch<AuthCubit>().state;
    final isAuthenticated = authState is AuthAuthenticated;
    final hasPassword = authState is AuthAuthenticated
        ? (authState.user?.hasPassword ?? true)
        : true;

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
            'Settings',
            style: AppTextStyles.header4Bold(color: textColor),
          ),
          centerTitle: true,
        ),
        body: ListView(
          padding: EdgeInsets.all(AppSpacing.custom16),
          children: [
            // ── Appearance ──────────────────────────────────────────────────
            SectionHeader(
              title: 'Appearance',
              textColor: textColor,
              primary: primary,
              padding: EdgeInsets.zero,
            ),
            AppGaps.h8,
            _SettingsCard(
              isDark: isDark,
              surfaceColor: surfaceColor,
              children: [
                _SettingsTile(
                  icon: Icons.dark_mode_outlined,
                  label: 'Dark Mode',
                  trailing: Transform.scale(
                    scale: 0.85,
                    child: Switch.adaptive(
                      value: darkModeOn,
                      onChanged: (_) =>
                          context.read<ThemeCubit>().toggleTheme(),
                      activeTrackColor: primary,
                      inactiveTrackColor: isDark
                          ? AppColors.grey700
                          : AppColors.grey300,
                    ),
                  ),
                  isDark: isDark,
                  textColor: textColor,
                  subTextColor: subTextColor,
                  primary: primary,
                ),
              ],
            ),
            AppGaps.h24,

            // ── Security ────────────────────────────────────────────────────
            SectionHeader(
              title: 'Security',
              textColor: textColor,
              primary: primary,
              padding: EdgeInsets.zero,
            ),
            AppGaps.h8,
            _SettingsCard(
              isDark: isDark,
              surfaceColor: surfaceColor,
              children: [
                _SettingsTile(
                  icon: Icons.lock_outline_rounded,
                  label: hasPassword ? 'Change Password' : 'Set a Password',
                  subtitle: hasPassword
                      ? 'Reset via email verification code'
                      : 'Add a password to also sign in with email',
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: isDark ? AppColors.grey600 : AppColors.grey400,
                  ),
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRoutes.forgotPassword),
                  isDark: isDark,
                  textColor: textColor,
                  subTextColor: subTextColor,
                  primary: primary,
                ),
              ],
            ),
            AppGaps.h24,

            // ── About ────────────────────────────────────────────────────────
            SectionHeader(
              title: 'About',
              textColor: textColor,
              primary: primary,
              padding: EdgeInsets.zero,
            ),
            AppGaps.h8,
            _SettingsCard(
              isDark: isDark,
              surfaceColor: surfaceColor,
              children: [
                _SettingsTile(
                  icon: Icons.info_outline_rounded,
                  label: 'App Version',
                  subtitle: '1.0.0 (Build 1)',
                  isDark: isDark,
                  textColor: textColor,
                  subTextColor: subTextColor,
                  primary: primary,
                ),
                _SettingsDivider(isDark: isDark),
                _SettingsTile(
                  icon: Icons.shield_outlined,
                  label: 'Privacy Policy',
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: isDark ? AppColors.grey600 : AppColors.grey400,
                  ),
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRoutes.termsPrivacy),
                  isDark: isDark,
                  textColor: textColor,
                  subTextColor: subTextColor,
                  primary: primary,
                ),
              ],
            ),

            // ── Danger Zone (Account Deletion — Apple/Google compliant) ─────
            if (isAuthenticated) ...[
              AppGaps.h24,
              SectionHeader(
                title: 'Account Management',
                textColor: textColor,
                primary: primary,
                padding: EdgeInsets.zero,
              ),
              AppGaps.h8,
              _SettingsCard(
                isDark: isDark,
                surfaceColor: surfaceColor,
                children: [
                  _SettingsTile(
                    icon: Icons.delete_forever_outlined,
                    label: 'Delete Account',
                    subtitle: 'Permanently delete your account and personal data',
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: AppColors.error.withValues(alpha: 0.7),
                    ),
                    onTap: () =>
                        _openDeleteAccountSheet(hasPassword: hasPassword),
                    isDark: isDark,
                    textColor: AppColors.error,
                    subTextColor: subTextColor,
                    primary: AppColors.error,
                  ),
                ],
              ),
            ],
            AppGaps.h32,
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Delete Account Confirmation Sheet
// ─────────────────────────────────────────────────────────────────────────────

class _DeleteAccountSheet extends StatefulWidget {
  final ProfileRepository repository;
  final bool hasPassword;
  final GoogleAuthService? googleAuthService;

  const _DeleteAccountSheet({
    required this.repository,
    required this.hasPassword,
    this.googleAuthService,
  });

  @override
  State<_DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<_DeleteAccountSheet> {
  final TextEditingController _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;
  String? _selectedReason;
  bool _isDeleting = false;
  String? _error;

  static const _reasons = [
    'Not using the app anymore',
    'Privacy concerns',
    'Switching account',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _passwordCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete() async {
    String? password;
    String? googleIdToken;

    if (widget.hasPassword) {
      final entered = _passwordCtrl.text.trim();
      if (entered.isEmpty) {
        setState(() => _error = 'Please enter your password to confirm.');
        return;
      }
      password = entered;
      FocusScope.of(context).unfocus();
      setState(() {
        _isDeleting = true;
        _error = null;
      });
    } else {
      final googleService = widget.googleAuthService;
      if (googleService == null) {
        setState(
          () => _error =
              'Google verification is unavailable right now. Please try again later.',
        );
        return;
      }
      setState(() {
        _isDeleting = true;
        _error = null;
      });
      try {
        final creds = await googleService.signIn();
        if (!mounted) return;
        if (creds == null) {
          // User dismissed the Google re-verification sheet.
          setState(() => _isDeleting = false);
          return;
        }
        googleIdToken = creds.idToken;
      } on ServerException catch (e) {
        if (!mounted) return;
        setState(() {
          _isDeleting = false;
          _error = e.message;
        });
        return;
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _isDeleting = false;
          _error = 'Google verification failed. Please try again.';
        });
        return;
      }
    }

    final result = await widget.repository.deleteAccount(
      password: password,
      googleIdToken: googleIdToken,
      reason: _selectedReason,
    );
    if (!mounted) return;

    switch (result) {
      case Ok():
        Navigator.of(context).pop(true);
      case Err(:final failure):
        setState(() {
          _isDeleting = false;
          _error = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final bgColor = isDark
        ? AppColors.darkBackground
        : AppColors.lightBackground;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final canSubmit = widget.hasPassword
        ? _passwordCtrl.text.trim().isNotEmpty && !_isDeleting
        : !_isDeleting;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            14,
            24,
            MediaQuery.of(context).padding.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: SheetHandle()),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.error,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Delete Account',
                      style: AppTextStyles.header4Bold(color: textColor),
                    ),
                  ),
                  GestureDetector(
                    onTap: _isDeleting ? null : () => Navigator.pop(context),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: textColor.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Warning box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  'This action is permanent and cannot be undone. Your profile, saved addresses, and account access will be permanently deleted. Accounts with active escrow bookings or open disputes must be resolved first.',
                  style: AppTextStyles.bodySmallRegular(
                    color: textColor.withValues(alpha: 0.8),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Optional reason chips
              Text(
                'Why are you leaving? (Optional)',
                style: AppTextStyles.bodySmallSemibold(
                  color: textColor.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _reasons.map((reason) {
                  final selected = _selectedReason == reason;
                  return GestureDetector(
                    onTap: _isDeleting
                        ? null
                        : () => setState(
                            () => _selectedReason = selected ? null : reason,
                          ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.error.withValues(alpha: 0.12)
                            : surfaceColor,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: selected
                              ? AppColors.error
                              : textColor.withValues(alpha: 0.12),
                        ),
                      ),
                      child: Text(
                        reason,
                        style: AppTextStyles.bodySmallMedium(
                          color: selected ? AppColors.error : textColor,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),

              if (widget.hasPassword) ...[
                // Password confirmation
                Text(
                  'Confirm your password *',
                  style: AppTextStyles.bodySmallSemibold(
                    color: textColor.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePassword,
                  enabled: !_isDeleting,
                  style: AppTextStyles.bodyMediumRegular(color: textColor),
                  decoration: InputDecoration(
                    hintText: 'Enter your current password',
                    hintStyle: AppTextStyles.bodyMediumRegular(
                      color: textColor.withValues(alpha: 0.35),
                    ),
                    filled: true,
                    fillColor: surfaceColor,
                    prefixIcon: Icon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: textColor.withValues(alpha: 0.5),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 18,
                        color: textColor.withValues(alpha: 0.5),
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: textColor.withValues(alpha: 0.12),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: textColor.withValues(alpha: 0.12),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.error,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ] else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: textColor.withValues(alpha: 0.10),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 20,
                        color: textColor.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Your account was created with Google Sign-In. Tap below to re-verify your Google account and permanently delete your account.',
                          style: AppTextStyles.bodySmallRegular(
                            color: textColor.withValues(alpha: 0.75),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              if (_error != null) ...[
                const SizedBox(height: 12),
                InlineErrorBanner(message: _error!),
              ],

              const SizedBox(height: 22),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isDeleting
                          ? null
                          : () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        side: BorderSide(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.15)
                              : Colors.black.withValues(alpha: 0.12),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: AppTextStyles.bodyMediumSemibold(
                          color: textColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: canSubmit ? _confirmDelete : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        disabledBackgroundColor: AppColors.error.withValues(
                          alpha: 0.35,
                        ),
                        minimumSize: const Size.fromHeight(50),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: _isDeleting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              widget.hasPassword
                                  ? 'Delete My Account'
                                  : 'Verify with Google & Delete',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodyMediumBold(
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
class _SettingsCard extends StatelessWidget {
  final bool isDark;
  final Color surfaceColor;
  final List<Widget> children;

  const _SettingsCard({
    required this.isDark,
    required this.surfaceColor,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(AppSpacing.custom16),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool isDark;
  final Color textColor;
  final Color subTextColor;
  final Color primary;

  const _SettingsTile({
    required this.icon,
    required this.label,
    this.subtitle,
    this.trailing,
    this.onTap,
    required this.isDark,
    required this.textColor,
    required this.subTextColor,
    required this.primary,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.custom16),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.custom16,
          vertical: AppSpacing.custom14,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: primary),
            ),
            SizedBox(width: AppSpacing.custom12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.bodyMediumMedium(color: textColor),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: AppTextStyles.bodySmallRegular(
                        color: subTextColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  final bool isDark;
  const _SettingsDivider({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 56),
      child: Divider(
        height: 1,
        thickness: 1,
        color: isDark
            ? AppColors.grey800.withValues(alpha: 0.6)
            : AppColors.grey200,
      ),
    );
  }
}
