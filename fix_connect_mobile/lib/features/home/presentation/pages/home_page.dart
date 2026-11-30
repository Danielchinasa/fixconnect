import 'package:fix_connect_mobile/app/app_config.dart';
import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/core/widgets/guest_auth_prompt.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/cubit/artisan_orders_cubit.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/cubit/my_bookings_cubit.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/pages/artisan_orders_page.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/pages/bookings_page.dart';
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

  void _switchToServicesTab() => setState(() => _currentNavIndex = 1);

  @override
  void initState() {
    super.initState();
    _currentNavIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    _currentNavIndex = _currentNavIndex;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    // Determine the user's auth status and flavor/role to show the right shell.
    final authState = context.watch<AuthCubit>().state;
    final isAuthenticated = authState is AuthAuthenticated;
    final isArtisan =
        AppConfig.isArtisan ||
        (isAuthenticated && authState.user?.role == UserRole.artisan);

    final tabs = isArtisan
        ? <Widget>[
            const ArtisanOrdersPage(),
            const _PlaceholderTab(
              label: 'Messages',
              icon: Icons.chat_bubble_rounded,
            ),
            MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => sl<ProfileCubit>()..fetchProfile()),
                BlocProvider(create: (_) => sl<AddressCubit>()..load()),
                BlocProvider(
                  create: (_) => sl<MyArtisanProfileCubit>()..load(),
                ),
                BlocProvider(create: (_) => sl<ReviewsCubit>()),
              ],
              child: const UserProfilePage(),
            ),
          ]
        : <Widget>[
            HomeTab(onSeeAllServices: _switchToServicesTab),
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
                icon: Icons.chat_bubble_outline_rounded,
                title: 'Your Messages',
                message:
                    'Sign in or create a free account to chat with artisans.',
              )
            else
              const _PlaceholderTab(
                label: 'Messages',
                icon: Icons.chat_bubble_rounded,
              ),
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

    return MultiBlocProvider(
      providers: [
        if (!isArtisan) ...[
          BlocProvider(create: (_) => sl<ServicesCubit>()..load()),
          BlocProvider(create: (_) => sl<FeaturedArtisansCubit>()..load()),
        ],
        if (isAuthenticated && isArtisan)
          BlocProvider(create: (_) => sl<ArtisanOrdersCubit>()..load()),
        if (isAuthenticated && !isArtisan)
          BlocProvider(create: (_) => sl<MyBookingsCubit>()..load()),
      ],
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: IndexedStack(index: safeIndex, children: tabs),
        bottomNavigationBar: HomeBottomNav(
          currentIndex: safeIndex,
          onTap: (i) => setState(() => _currentNavIndex = i),
          primary: primary,
          isDark: isDark,
          isArtisanMode: isArtisan,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Temporary placeholder shown for tabs not yet built.
// Replaced feature-by-feature with the real implementation.
// ─────────────────────────────────────────────────────────────────────────────
class _PlaceholderTab extends StatelessWidget {
  final String label;
  final IconData icon;

  const _PlaceholderTab({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;

    return SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: primary.withValues(alpha: 0.25)),
            const SizedBox(height: 16),
            Text(
              '$label — Coming Soon',
              style: AppTextStyles.bodyLargeSemibold(
                color: textColor.withValues(alpha: 0.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
