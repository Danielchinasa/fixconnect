import 'package:fix_connect_mobile/app/app_config.dart';
import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/core/notifications/notification_badge_controller.dart';
import 'package:fix_connect_mobile/core/widgets/guest_auth_prompt.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/cubit/artisan_orders_cubit.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/cubit/my_bookings_cubit.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/pages/artisan_orders_page.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/pages/bookings_page.dart';
import 'package:fix_connect_mobile/features/earnings/presentation/pages/artisan_earnings_page.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/featured_artisans_cubit.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/my_artisan_profile_cubit.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/services_cubit.dart';
import 'package:fix_connect_mobile/features/home/presentation/pages/home_tab.dart';
import 'package:fix_connect_mobile/features/home/presentation/pages/services_all_page.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/home_bottom_nav.dart';
import 'package:fix_connect_mobile/features/profile/presentation/cubit/address_cubit.dart';
import 'package:fix_connect_mobile/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:fix_connect_mobile/features/profile/presentation/cubit/reviews_cubit.dart';
import 'package:fix_connect_mobile/features/profile/presentation/pages/user_profile_page.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/cubit/auth_cubit.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/entities/user_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// 📚 CONCEPT: Navigation Shell Pattern
// The HomePage is now a "shell" — its ONLY job is managing which tab is active.
// All real content is delegated to the individual tab widgets.
//
// IndexedStack renders ALL children at once but only SHOWS the one at `index`.
// Why not PageView? PageView destroys/rebuilds pages when you swipe away.
// IndexedStack keeps them all alive → scroll position preserved when switching tabs.
class HomePage extends StatefulWidget {
  final int initialIndex;
  const HomePage({super.key, this.initialIndex = 0});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late int _currentNavIndex;
  late final bool _isAuthenticated;
  late final bool _isArtisan;

  void _switchToServicesTab() => setState(() => _currentNavIndex = 1);

  @override
  void initState() {
    super.initState();
    _currentNavIndex = widget.initialIndex;
    // Snapshot the session mode this HomePage instance was created for.
    // MyApp's root BlocListener replaces HomePage via pushNamedAndRemoveUntil
    // on every auth transition (login / logout / guest), so keeping the
    // provider tree stable here prevents tearing down cubits or remounting
    // tabs (which caused ProviderNotFoundException red screens and 401s)
    // during the transition frames before the route is replaced.
    final authState = context.read<AuthCubit>().state;
    _isAuthenticated = authState is AuthAuthenticated;
    _isArtisan =
        AppConfig.isArtisan ||
        (authState is AuthAuthenticated &&
            authState.user?.role == UserRole.artisan);
    if (_isAuthenticated) {
      NotificationBadgeController.instance.syncFromUnread();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final isAuthenticated = _isAuthenticated;
    final isArtisan = _isArtisan;

    // Artisan app requires authentication; if HomePage is ever built while
    // unauthenticated, render a clean placeholder while MyApp routes to login.
    if (isArtisan && !isAuthenticated) {
      return Scaffold(backgroundColor: theme.scaffoldBackgroundColor);
    }

    final tabs = isArtisan
        ? <Widget>[
            const ArtisanOrdersPage(),
            const ArtisanEarningsPage(),
            MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => sl<ProfileCubit>()..fetchProfile()),
                BlocProvider(create: (_) => sl<AddressCubit>()..load()),
                BlocProvider(create: (_) => sl<ReviewsCubit>()),
              ],
              child: const UserProfilePage(),
            ),
          ]
        : <Widget>[
            HomeTab(
              onSeeAllServices: _switchToServicesTab,
              hasAuthProviders: isAuthenticated,
            ),
            const ServicesAllPage(),
            if (!isAuthenticated)
              const GuestPromptView(
                icon: Icons.calendar_today_rounded,
                title: 'See Your Bookings',
                message:
                    'Sign in or create a free account to book artisans and track your jobs.',
              )
            else
              const BookingsPage(),
            if (!isAuthenticated)
              const GuestPromptView(
                icon: Icons.person_outline_rounded,
                title: 'Your Profile',
                message:
                    'Sign in or create a free account to manage your details and saved addresses.',
              )
            else
              MultiBlocProvider(
                providers: [
                  BlocProvider(
                    create: (_) => sl<ProfileCubit>()..fetchProfile(),
                  ),
                  BlocProvider(create: (_) => sl<AddressCubit>()..load()),
                  BlocProvider(create: (_) => sl<ReviewsCubit>()..load()),
                ],
                child: const UserProfilePage(),
              ),
          ];

    final safeIndex = _currentNavIndex.clamp(0, tabs.length - 1);

    final providers = [
      if (!isArtisan) ...[
        BlocProvider(create: (_) => sl<ServicesCubit>()..load()),
        BlocProvider(create: (_) => sl<FeaturedArtisansCubit>()..load()),
      ],
      if (isAuthenticated && isArtisan) ...[
        BlocProvider(create: (_) => sl<ArtisanOrdersCubit>()..load()),
        BlocProvider(create: (_) => sl<MyArtisanProfileCubit>()..load()),
      ],
      if (isAuthenticated && !isArtisan) ...[
        BlocProvider(create: (_) => sl<MyBookingsCubit>()..load()),
        BlocProvider(create: (_) => sl<AddressCubit>()..load()),
      ],
    ];

    final scaffold = Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: IndexedStack(index: safeIndex, children: tabs),
      bottomNavigationBar: ListenableBuilder(
        listenable: NotificationBadgeController.instance,
        builder: (context, _) => HomeBottomNav(
          currentIndex: safeIndex,
          onTap: (i) {
            NotificationBadgeController.instance.clearForTab(
              i,
              isArtisan: isArtisan,
            );
            setState(() => _currentNavIndex = i);
          },
          primary: primary,
          isDark: isDark,
          isArtisanMode: isArtisan,
          badgeIndices: NotificationBadgeController.instance.badgeIndices(
            isArtisan: isArtisan,
          ),
        ),
      ),
    );

    if (providers.isEmpty) return scaffold;

    return MultiBlocProvider(providers: providers, child: scaffold);
  }
}
