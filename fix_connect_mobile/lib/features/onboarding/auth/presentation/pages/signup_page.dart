import 'package:fix_connect_mobile/app/app_config.dart';
import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/core/network/token_storage.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:fix_connect_mobile/core/widgets/button_primary.dart';
import 'package:fix_connect_mobile/core/widgets/city_area_picker_sheet.dart';
import 'package:fix_connect_mobile/core/widgets/google_sign_in_button.dart';
import 'package:fix_connect_mobile/core/widgets/input_primary.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/cubit/auth_cubit.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/data/models/otp_args.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/data/services/google_auth_service.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/entities/user_entity.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/presentation/blocs/signup_bloc.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  final _firstNameFocus = FocusNode();
  final _lastNameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _cityFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmPasswordFocus = FocusNode();

  bool _passwordObscured = true;
  bool _confirmPasswordObscured = true;
  final String _selectedRole = AppConfig.defaultRole;

  bool get _passwordsMatch => _confirmPasswordCtrl.text == _passwordCtrl.text;

  bool get _canSignUp =>
      _firstNameCtrl.text.trim().isNotEmpty &&
      _lastNameCtrl.text.trim().isNotEmpty &&
      _emailCtrl.text.trim().isNotEmpty &&
      _phoneCtrl.text.trim().isNotEmpty &&
      _cityCtrl.text.trim().isNotEmpty &&
      _passwordCtrl.text.length >= 6 &&
      _passwordsMatch;

  @override
  void initState() {
    super.initState();
    _firstNameCtrl.addListener(_onChanged);
    _lastNameCtrl.addListener(_onChanged);
    _emailCtrl.addListener(_onChanged);
    _phoneCtrl.addListener(_onChanged);
    _cityCtrl.addListener(_onChanged);
    _passwordCtrl.addListener(_onChanged);
    _confirmPasswordCtrl.addListener(_onChanged);
  }

  void _onChanged() => setState(() {});

  void _togglePasswordObscured() {
    setState(() => _passwordObscured = !_passwordObscured);
  }

  void _toggleConfirmPasswordObscured() {
    setState(() => _confirmPasswordObscured = !_confirmPasswordObscured);
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    _firstNameFocus.dispose();
    _lastNameFocus.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    _cityFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  Future<void> _showCityAreaPicker() async {
    final picked = await showCityAreaPickerSheet(
      context,
      currentLocation: _cityCtrl.text,
      title: 'Select Your City & Area',
      subtitle: 'Pick your neighborhood (e.g. Lugbe, Abuja)',
    );
    if (picked != null && mounted) {
      _cityCtrl.text = picked.displayLabel;
    }
  }

  void _goBackToLogin() {
    Navigator.of(context).pushReplacementNamed(AppRoutes.login);
  }

  void _submit() {
    context.read<SignupBloc>().add(
      SignupSubmitted(
        firstName: _firstNameCtrl.text.trim(),
        lastName: _lastNameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        password: _passwordCtrl.text,
        role: _selectedRole,
        city: _cityCtrl.text.trim(),
      ),
    );
  }

  void _clearWrongRoleSession() {
    if (sl.isRegistered<TokenStorage>()) {
      sl<TokenStorage>().clear();
    }
    if (sl.isRegistered<GoogleAuthService>()) {
      sl<GoogleAuthService>().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final textColor = context.textColor;
    final primary = context.primary;
    final accent = isDark ? AppColors.sand : primary;
    final scheme = Theme.of(context).colorScheme;

    return BlocListener<SignupBloc, SignupState>(
      listener: (context, state) {
        if (state is SignupSuccess) {
          Navigator.of(context).pushNamed(
            AppRoutes.otp,
            arguments: OtpArgs(
              email: state.email,
              source: OtpSource.signup,
              role: _selectedRole == 'ARTISAN'
                  ? UserRole.artisan
                  : UserRole.customer,
            ),
          );
        } else if (state is SignupGoogleSuccess) {
          final role = state.user.role;
          if (AppConfig.isArtisan && role != UserRole.artisan) {
            _clearWrongRoleSession();
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: const Text(
                    'This is a Customer account. Please sign in with a Worker account.',
                    style: TextStyle(color: Colors.white),
                  ),
                  backgroundColor: scheme.error,
                ),
              );
            return;
          }
          if (AppConfig.isCustomer && role == UserRole.artisan) {
            _clearWrongRoleSession();
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: const Text(
                    'This is a Worker account. Please use the FixConnect Pro app.',
                    style: TextStyle(color: Colors.white),
                  ),
                  backgroundColor: scheme.error,
                ),
              );
            return;
          }
          if (AppConfig.isArtisan && state.isNewUser) {
            Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.artisanSetup,
              (_) => false,
              arguments: state.user,
            );
            return;
          }
          context.read<AuthCubit>().logIn(state.user);
        } else if (state is SignupFailure) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  state.message,
                  style: const TextStyle(color: Colors.white),
                ),
                backgroundColor: scheme.error,
              ),
            );
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.custom16),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.only(
                      top: AppSpacing.custom24,
                      bottom: AppSpacing.custom16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Brand Badge & Header ────────────────────────────
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.cyprus,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                AppConfig.isArtisan
                                    ? Icons.construction_rounded
                                    : Icons.home_repair_service_rounded,
                                color: AppColors.sand,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppConfig.appName,
                                  style: AppTextStyles.bodySmallBold(
                                    color: accent,
                                  ),
                                ),
                                Text(
                                  AppConfig.isArtisan
                                      ? 'Create Worker Account'
                                      : 'Create Free Account',
                                  style: AppTextStyles.header4Bold(
                                    color: textColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        AppGaps.h8,
                        Text(
                          AppConfig.isArtisan
                              ? 'Sign up in 1 minute to start getting job requests near you.'
                              : 'Sign up in 1 minute to book trusted workers safely.',
                          style: AppTextStyles.bodyMediumRegular(
                            color: textColor.withValues(alpha: 0.65),
                          ),
                        ),
                        AppGaps.h24,

                        // ── Name Row ────────────────────────────────────────
                        Row(
                          children: [
                            Expanded(
                              child: InputPrimary(
                                focusNode: _firstNameFocus,
                                controller: _firstNameCtrl,
                                autofocus: true,
                                label: 'First name',
                              ),
                            ),
                            SizedBox(width: AppSpacing.custom12),
                            Expanded(
                              child: InputPrimary(
                                focusNode: _lastNameFocus,
                                controller: _lastNameCtrl,
                                label: 'Last name',
                              ),
                            ),
                          ],
                        ),
                        AppGaps.h10,

                        // ── Phone Number ────────────────────────────────────
                        InputPrimary(
                          focusNode: _phoneFocus,
                          controller: _phoneCtrl,
                          label: 'Phone number (e.g. 08012345678)',
                          keyboardType: TextInputType.phone,
                          prefixIcon: Icon(
                            Icons.phone_outlined,
                            color: accent,
                          ),
                        ),
                        AppGaps.h10,

                        // ── Email ───────────────────────────────────────────
                        InputPrimary(
                          focusNode: _emailFocus,
                          controller: _emailCtrl,
                          label: 'Email address',
                          keyboardType: TextInputType.emailAddress,
                          prefixIcon: Icon(
                            Icons.mail_outline_rounded,
                            color: accent,
                          ),
                        ),
                        AppGaps.h10,

                        // ── City & Area ─────────────────────────────────────
                        GestureDetector(
                          onTap: _showCityAreaPicker,
                          child: AbsorbPointer(
                            child: InputPrimary(
                              focusNode: _cityFocus,
                              controller: _cityCtrl,
                              label: 'Select your city & area',
                              prefixIcon: Icon(
                                Icons.location_on_outlined,
                                color: accent,
                              ),
                              suffixIcon: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: accent,
                              ),
                            ),
                          ),
                        ),
                        AppGaps.h10,

                        // ── Password ────────────────────────────────────────
                        InputPrimary(
                          obscureText: _passwordObscured,
                          focusNode: _passwordFocus,
                          controller: _passwordCtrl,
                          label: 'Password (min. 6 characters)',
                          prefixIcon: Icon(
                            Icons.lock_outline_rounded,
                            color: accent,
                          ),
                          suffixIcon: Padding(
                            padding: EdgeInsets.only(right: AppSpacing.custom4),
                            child: GestureDetector(
                              onTap: _togglePasswordObscured,
                              child: Icon(
                                _passwordObscured
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: AppSpacing.custom24,
                                color: textColor.withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                        ),
                        AppGaps.h10,

                        // ── Confirm Password ────────────────────────────────
                        InputPrimary(
                          obscureText: _confirmPasswordObscured,
                          focusNode: _confirmPasswordFocus,
                          controller: _confirmPasswordCtrl,
                          label: 'Confirm password',
                          prefixIcon: Icon(
                            Icons.lock_outline_rounded,
                            color: accent,
                          ),
                          suffixIcon: Padding(
                            padding: EdgeInsets.only(right: AppSpacing.custom4),
                            child: GestureDetector(
                              onTap: _toggleConfirmPasswordObscured,
                              child: Icon(
                                _confirmPasswordObscured
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: AppSpacing.custom24,
                                color: textColor.withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                        ),
                        if (_confirmPasswordCtrl.text.isNotEmpty &&
                            !_passwordsMatch) ...[
                          AppGaps.h4,
                          Text(
                            'Passwords do not match',
                            style: AppTextStyles.bodySmallMedium(
                              color: AppColors.error,
                            ),
                          ),
                        ],
                        AppGaps.h24,

                        // ── Create Account & Google Buttons ─────────────────
                        BlocBuilder<SignupBloc, SignupState>(
                          builder: (context, state) {
                            final isFormLoading = state is SignupLoading;
                            final isGoogleLoading =
                                state is SignupGoogleLoading;
                            final isBusy = isFormLoading || isGoogleLoading;
                            return Column(
                              children: [
                                ButtonPrimary(
                                  enabled: _canSignUp && !isBusy,
                                  isLoading: isFormLoading,
                                  text: 'Create Account',
                                  bgColor: primary,
                                  onTap: _submit,
                                ),
                                AppGaps.h16,
                                const AuthOrDivider(),
                                AppGaps.h16,
                                GoogleSignInButton(
                                  label: 'Continue with Google',
                                  isLoading: isGoogleLoading,
                                  enabled: !isBusy,
                                  onTap: () => context.read<SignupBloc>().add(
                                    SignupWithGoogleRequested(
                                      role: _selectedRole,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        AppGaps.h16,

                        // ── Terms & Privacy (readable & tappable) ───────────
                        Center(
                          child: RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(
                              text: 'By signing up, you agree to our ',
                              style: AppTextStyles.bodySmallRegular(
                                color: textColor.withValues(alpha: 0.6),
                              ),
                              children: [
                                TextSpan(
                                  text: 'Terms & Privacy Policy',
                                  style: AppTextStyles.bodySmallSemibold(
                                    color: accent,
                                  ),
                                  recognizer: TapGestureRecognizer()
                                    ..onTap = () => Navigator.of(
                                      context,
                                    ).pushNamed(AppRoutes.termsPrivacy),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Footer Links ────────────────────────────────────────────
                Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.custom8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Already have an account?',
                            style: AppTextStyles.bodyMediumRegular(
                              color: textColor.withValues(alpha: 0.7),
                            ),
                          ),
                          TextButton(
                            onPressed: _goBackToLogin,
                            child: Text(
                              'Sign In',
                              style: AppTextStyles.bodyMediumBold(
                                color: accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (AppConfig.isCustomer)
                        TextButton(
                          onPressed: () =>
                              context.read<AuthCubit>().continueAsGuest(),
                          child: Text(
                            'Browse Services as Guest',
                            style: AppTextStyles.bodySmallMedium(
                              color: textColor.withValues(alpha: 0.6),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
