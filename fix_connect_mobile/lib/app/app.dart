import 'package:fix_connect_mobile/app/app_config.dart';
import 'package:fix_connect_mobile/app/router/app_navigator.dart';
import 'package:fix_connect_mobile/app/router/app_router.dart';
import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/core/notifications/push_notification_service.dart';
import 'package:fix_connect_mobile/core/utils/onboarding_prefs.dart';
import 'package:fix_connect_mobile/core/utils/screen_util.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/cubit/auth_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'theme/app_theme.dart';
import 'theme/theme_cubit.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Initialize ScreenUtil to get the screen dimensions
    ScreenUtil.init(context);

    return BlocListener<AuthCubit, AuthState>(
      // Only navigate when actually transitioning between auth states.
      // Prevents re-navigation when AuthCubit emits a fresh user on profile refresh.
      listenWhen: (previous, current) =>
          (previous is! AuthAuthenticated && current is AuthAuthenticated) ||
          (previous is! AuthGuest && current is AuthGuest) ||
          (previous is! AuthUnauthenticated && current is AuthUnauthenticated),
      listener: (context, state) async {
        final nav = AppNavigator.navigatorKey.currentState;
        if (nav == null) return;
        if (state is AuthAuthenticated) {
          PushNotificationService.registerDeviceToken();
          final pendingRoute = AppNavigator.pendingRoute;
          final pendingArgs = AppNavigator.pendingArguments;
          AppNavigator.clearPendingRoute();
          nav.pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
          if (pendingRoute != null) {
            nav.pushNamed(pendingRoute, arguments: pendingArgs);
          } else {
            PushNotificationService.consumePendingTap();
          }
        } else if (state is AuthGuest) {
          AppNavigator.clearPendingRoute();
          nav.pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
        } else if (state is AuthUnauthenticated) {
          AppNavigator.clearPendingRoute();
          final seen = await OnboardingPrefs.hasSeenOnboarding();
          nav.pushNamedAndRemoveUntil(
            seen ? AppRoutes.login : AppRoutes.onboarding,
            (_) => false,
          );
        }
      },
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp(
            title: AppConfig.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.system,
            initialRoute: AppRoutes.splash,
            onGenerateRoute: RouteGenerator.generateRoute,
            navigatorKey: AppNavigator.navigatorKey,
            navigatorObservers: [AppNavigator.routeObserver],
          );
        },
      ),
    );
  }
}
