import 'package:fix_connect_mobile/app/app_config.dart';
import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/core/network/token_storage.dart';
import 'package:fix_connect_mobile/core/widgets/google_sign_in_button.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/cubit/auth_cubit.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/data/models/otp_args.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/data/services/google_auth_service.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/entities/user_entity.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/presentation/blocs/login_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/core/widgets/button_primary.dart';
import 'package:fix_connect_mobile/core/widgets/input_primary.dart';
import 'package:flutter/material.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _textEditingControllerEmail =
      TextEditingController();
  final TextEditingController _textEditingControllerPassword =
      TextEditingController();
  final FocusNode _focusNodeEmail = FocusNode();
  final FocusNode _focusNodePassword = FocusNode();

  bool _passwordObscured = true;

  bool get _canLogin =>
      _textEditingControllerEmail.text.trim().isNotEmpty &&
      _textEditingControllerPassword.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _textEditingControllerEmail.addListener(() => setState(() {}));
    _textEditingControllerPassword.addListener(() => setState(() {}));
  }

  void _togglePasswordObscured() {
    setState(() {
      _passwordObscured = !_passwordObscured;
    });
  }

  @override
  void dispose() {
    _textEditingControllerPassword.dispose();
    _textEditingControllerEmail.dispose();
    _focusNodeEmail.dispose();
    _focusNodePassword.dispose();
    super.dispose();
  }

  void gotoSignUp() {
    Navigator.of(context).pushReplacementNamed(AppRoutes.signup);
  }

  void gotoForgotPasswordPage() {
    Navigator.of(context).pushNamed(AppRoutes.forgotPassword);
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
    return BlocListener<LoginBloc, LoginState>(
      listener: (context, state) {
        if (state is LoginSuccess) {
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
                  backgroundColor: Theme.of(context).colorScheme.error,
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
                  backgroundColor: Theme.of(context).colorScheme.error,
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
        } else if (state is LoginEmailNotVerified) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  state.message,
                  style: const TextStyle(color: Colors.white),
                ),
                backgroundColor: Theme.of(context).colorScheme.primary,
              ),
            );
          Navigator.of(context).pushNamed(
            AppRoutes.otp,
            arguments: OtpArgs(
              email: state.email,
              source: OtpSource.login,
              role: AppConfig.isArtisan ? UserRole.artisan : UserRole.customer,
            ),
          );
        } else if (state is LoginFailure) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  state.message,
                  style: const TextStyle(color: Colors.white),
                ),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.custom16),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Text(
                          AppConfig.appName,
                          style: Theme.of(context).textTheme.displayLarge,
                        ),
                        AppGaps.h4,
                        Text(
                          'Hi! Welcome back, we\'ve missed you.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        AppGaps.h32,

                        /// Email
                        InputPrimary(
                          focusNode: _focusNodeEmail,
                          controller: _textEditingControllerEmail,
                          autofocus: true,
                          label: 'Enter your email',
                          prefixIcon: Icon(
                            Icons.email,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),

                        AppGaps.h8,

                        /// Password
                        InputPrimary(
                          obscureText: _passwordObscured,
                          focusNode: _focusNodePassword,
                          controller: _textEditingControllerPassword,
                          label: 'Enter your password',
                          prefixIcon: Icon(
                            Icons.lock,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          suffixIcon: Padding(
                            padding: EdgeInsets.only(right: AppSpacing.custom4),
                            child: GestureDetector(
                              onTap: _togglePasswordObscured,
                              child: Icon(
                                _passwordObscured
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                size: AppSpacing.custom24,
                              ),
                            ),
                          ),
                        ),

                        AppGaps.h8,
                        Align(
                          alignment: Alignment.centerRight,
                          child: GestureDetector(
                            onTap: gotoForgotPasswordPage,
                            child: Text(
                              'Forgot password?',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(context).primaryColor,
                                  ),
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ),
                        AppGaps.h24,

                        /// Sign in & Google buttons
                        BlocBuilder<LoginBloc, LoginState>(
                          builder: (context, state) {
                            final isEmailLoading = state is LoginLoading;
                            final isGoogleLoading = state is LoginGoogleLoading;
                            final isBusy = isEmailLoading || isGoogleLoading;
                            return Column(
                              children: [
                                ButtonPrimary(
                                  text: 'Sign In',
                                  bgColor: Theme.of(context).primaryColor,
                                  enabled: _canLogin && !isBusy,
                                  isLoading: isEmailLoading,
                                  onTap: () => context.read<LoginBloc>().add(
                                    LoginSubmitted(
                                      email: _textEditingControllerEmail.text
                                          .trim(),
                                      password:
                                          _textEditingControllerPassword.text,
                                    ),
                                  ),
                                ),
                                AppGaps.h16,
                                const AuthOrDivider(),
                                AppGaps.h16,
                                GoogleSignInButton(
                                  label: 'Continue with Google',
                                  isLoading: isGoogleLoading,
                                  enabled: !isBusy,
                                  onTap: () => context.read<LoginBloc>().add(
                                    LoginWithGoogleRequested(
                                      role: AppConfig.defaultRole,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Don\'t have an account?',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    TextButton(
                      onPressed: gotoSignUp,
                      child: Text(
                        'Sign Up',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).primaryColor,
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
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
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
