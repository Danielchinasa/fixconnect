import 'package:fix_connect_mobile/app/router/app_navigator.dart';
import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/widgets/city_area_picker_sheet.dart';
import 'package:fix_connect_mobile/core/widgets/guest_auth_prompt.dart';
import 'package:fix_connect_mobile/features/bookings/data/models/booking_model.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/cubit/artisan_orders_cubit.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/cubit/my_bookings_cubit.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/home/data/models/home_filter.dart';
import 'package:fix_connect_mobile/features/home/utils/artisan_location_helper.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/action_needed_banner.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/artisan_list_tile.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/empty_search_result.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/filter_sheet.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/home_header.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/home_search_bar.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/section_header.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/service_category_grid.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/featured_artisans_cubit.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/services_cubit.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/top_artisans_section.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/cubit/auth_cubit.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/entities/user_entity.dart';
import 'package:fix_connect_mobile/features/profile/data/models/saved_address.dart';
import 'package:fix_connect_mobile/features/profile/presentation/cubit/address_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// 📚 CONCEPT: Widget Extraction / Decomposition
// The HomeTab is carved out of the original HomePage so the shell (HomePage)
// can focus only on navigation. HomeTab handles all the home-specific state
// and UI independently. Each tab lives in its own class — easy to find, test,
// and change without touching anything else.
class HomeTab extends StatefulWidget {
  final VoidCallback? onSeeAllServices;
  final bool hasAuthProviders;

  const HomeTab({
    super.key,
    this.onSeeAllServices,
    this.hasAuthProviders = true,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with RouteAware {
  String _selectedLocation = ArtisanLocationHelper.allLocationsLabel;
  bool _userPickedLocation = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  HomeFilter _filter = HomeFilter.empty;

  bool get _isSearching => _searchQuery.isNotEmpty || _filter.isActive;

  /// Returns a time-of-day greeting: morning / afternoon / evening.
  String get _timeGreeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  /// Extracts just the first name from the authenticated user, falling back
  /// to a generic greeting when the user or name is unavailable.
  String _buildGreeting(AuthState authState) {
    if (authState is AuthAuthenticated) {
      final name = authState.user?.name.trim() ?? '';
      if (name.isNotEmpty) {
        final firstName = name.split(' ').first;
        return '$_timeGreeting, $firstName!';
      }
    }
    return '$_timeGreeting!';
  }

  List<ArtisanModel> _filteredArtisans(List<ArtisanModel> artisans) {
    return artisans.where((a) {
      final query = _searchQuery.toLowerCase();
      final matchesQuery =
          query.isEmpty ||
          a.name.toLowerCase().contains(query) ||
          a.specialty.toLowerCase().contains(query) ||
          a.categories.any((c) => c.name.toLowerCase().contains(query));
      final matchesCategory =
          _filter.category == null ||
          a.specialty.toLowerCase().contains(_filter.category!.toLowerCase()) ||
          a.categories.any(
            (c) => c.name.toLowerCase() == _filter.category!.toLowerCase(),
          );
      final matchesRating = a.rating >= _filter.minRating;
      final matchesVerified = !_filter.verifiedOnly || a.isVerified;
      final matchesArea = ArtisanLocationHelper.matchesAreaFilter(
        a,
        _filter.area,
      );
      return matchesQuery &&
          matchesCategory &&
          matchesRating &&
          matchesVerified &&
          matchesArea;
    }).toList();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Subscribe to route events so we can reload when returning to this tab.
    AppNavigator.routeObserver.subscribe(this, ModalRoute.of(context)!);
  }

  @override
  void dispose() {
    AppNavigator.routeObserver.unsubscribe(this);
    _searchController.dispose();
    super.dispose();
  }

  /// Called when a route above this one was popped, making this visible again.
  @override
  void didPopNext() {
    context.read<FeaturedArtisansCubit>().load();
    context.read<ServicesCubit>().load();
    final authState = context.read<AuthCubit>().state;
    if (widget.hasAuthProviders && authState is AuthAuthenticated) {
      if (authState.user?.role == UserRole.artisan) {
        context.read<ArtisanOrdersCubit>().load();
      } else {
        context.read<MyBookingsCubit>().load();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final primary = theme.colorScheme.primary;
    final authState = context.watch<AuthCubit>().state;
    final isAuthenticated = authState is AuthAuthenticated;
    final canReadAuthCubits = widget.hasAuthProviders && isAuthenticated;
    final isArtisan =
        isAuthenticated && authState.user?.role == UserRole.artisan;

    List<BookingModel> activeBookings = const [];
    if (canReadAuthCubits) {
      if (isArtisan) {
        final ordersState = context.watch<ArtisanOrdersCubit>().state;
        if (ordersState is ArtisanOrdersLoaded) {
          activeBookings = ordersState.orders;
        }
      } else {
        final bookingsState = context.watch<MyBookingsCubit>().state;
        if (bookingsState is MyBookingsLoaded) {
          activeBookings = bookingsState.bookings;
        }
      }
    }

    final artisanState = context.watch<FeaturedArtisansCubit>().state;
    // Watch ServicesCubit so the UI rebuilds when categories load.
    context.watch<ServicesCubit>();
    final savedAddresses = (canReadAuthCubits && !isArtisan)
        ? switch (context.watch<AddressCubit>().state) {
            AddressLoaded(:final addresses) => addresses,
            _ => const <SavedAddress>[],
          }
        : const <SavedAddress>[];

    if (!_userPickedLocation) {
      String? resolved;
      // Default to the city selected during signup / saved on the user profile.
      if (authState is AuthAuthenticated &&
          (authState.user?.city?.trim().isNotEmpty ?? false)) {
        resolved = authState.user!.city!.trim();
      } else if (savedAddresses.isNotEmpty) {
        final def = savedAddresses.firstWhere(
          (a) => a.isDefault,
          orElse: () => savedAddresses.first,
        );
        final parts = [
          if (def.city.trim().isNotEmpty) def.city.trim(),
          if (def.state.trim().isNotEmpty) def.state.trim(),
        ];
        if (parts.isNotEmpty) resolved = parts.join(', ');
      }
      resolved ??= ArtisanLocationHelper.allLocationsLabel;
      _selectedLocation = resolved;
      ArtisanLocationHelper.selectedLocation = resolved;
    }

    final rawArtisans = artisanState is FeaturedArtisansLoaded
        ? artisanState.artisans
        : <ArtisanModel>[];
    final featuredArtisans = ArtisanLocationHelper.filterByLocation(
      rawArtisans,
      _selectedLocation,
    );
    final isLoadingArtisans =
        artisanState is FeaturedArtisansInitial ||
        artisanState is FeaturedArtisansLoading;
    final artisansError = artisanState is FeaturedArtisansError
        ? artisanState.message
        : null;

    // 📚 CONCEPT: CustomScrollView + Slivers
    // A CustomScrollView lets you mix scrollable "slivers" (slices of scroll) —
    // headers, lists, grids — all sharing one scroll controller.
    // SliverToBoxAdapter wraps a regular (non-sliver) widget so it can live
    // inside a CustomScrollView.
    return SafeArea(
      child: RefreshIndicator(
        color: primary,
        onRefresh: () async {
          await Future.wait([
            context.read<FeaturedArtisansCubit>().load(),
            context.read<ServicesCubit>().load(),
            if (canReadAuthCubits && isArtisan)
              context.read<ArtisanOrdersCubit>().load(),
            if (canReadAuthCubits && !isArtisan)
              context.read<MyBookingsCubit>().load(),
          ]);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: HomeHeader(
                location: _selectedLocation,
                greeting: _buildGreeting(authState),
                onLocationTap: _showLocationPicker,
                onNotificationTap: () {
                  if (authState is! AuthAuthenticated) {
                    showGuestAuthSheet(
                      context,
                      title: 'Sign in for Notifications',
                      message:
                          'Create a free account or sign in to get updates on your bookings.',
                      pendingRoute: AppRoutes.notifications,
                    );
                    return;
                  }
                  Navigator.of(context).pushNamed(AppRoutes.notifications);
                },
                textColor: textColor,
                primary: primary,
                isDark: isDark,
              ),
            ),
            SliverToBoxAdapter(
              child: HomeSearchBar(
                controller: _searchController,
                surfaceColor: surfaceColor,
                textColor: textColor,
                primary: primary,
                hasText: _searchQuery.isNotEmpty,
                hasActiveFilter: _filter.isActive,
                onChanged: (q) => setState(() => _searchQuery = q),
                onSubmitted: () => Navigator.of(
                  context,
                ).pushNamed(AppRoutes.searchResults, arguments: _searchQuery),
                onFilterTap: _showFilterSheet,
              ),
            ),
            if (!_isSearching) ...[
              if (activeBookings.isNotEmpty)
                SliverToBoxAdapter(
                  child: ActionNeededBanner(
                    bookings: activeBookings,
                    isArtisan: isArtisan,
                  ),
                ),
              SliverToBoxAdapter(child: AppGaps.h24),
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'What do you need fixed?',
                  actionLabel: 'See all',
                  onAction: () => widget.onSeeAllServices?.call(),
                  textColor: textColor,
                  primary: primary,
                ),
              ),
              SliverToBoxAdapter(child: AppGaps.h8),
              SliverToBoxAdapter(
                child: ServiceCategoryGrid(
                  primary: primary,
                  textColor: textColor,
                  surfaceColor: surfaceColor,
                  isDark: isDark,
                ),
              ),
            ],
            SliverToBoxAdapter(child: AppGaps.h24),
            if (_isSearching)
              ..._buildSearchResults(
                featuredArtisans,
                textColor,
                surfaceColor,
                primary,
              )
            else
              ..._buildHomeContent(
                featuredArtisans,
                isLoadingArtisans,
                artisansError,
                textColor,
                surfaceColor,
                primary,
                isDark,
              ),
            // Extra bottom padding so content doesn't hide behind the nav bar.
            // 📚 CONCEPT: MediaQuery.of(context).padding.bottom gives the safe-area
            // inset (the notch/home indicator). We add 80 for the nav bar height.
            SliverToBoxAdapter(
              child: SizedBox(
                height: MediaQuery.of(context).padding.bottom + 80,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSearchResults(
    List<ArtisanModel> artisans,
    Color textColor,
    Color surfaceColor,
    Color primary,
  ) {
    final results = _filteredArtisans(artisans);
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Text(
                '${results.length} result${results.length == 1 ? '' : 's'} found',
                style: AppTextStyles.bodyLargeBold(color: textColor),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _clearSearch,
                child: Text(
                  'Clear all',
                  style: AppTextStyles.bodyMediumSemibold(color: primary),
                ),
              ),
            ],
          ),
        ),
      ),
      SliverToBoxAdapter(child: AppGaps.h8),
      if (results.isEmpty)
        SliverToBoxAdapter(
          child: EmptySearchResult(
            query: _searchQuery,
            textColor: textColor,
            primary: primary,
          ),
        )
      else
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => ArtisanListTile(
              artisan: results[index],
              surfaceColor: surfaceColor,
              textColor: textColor,
              primary: primary,
              onTap: () => Navigator.of(
                context,
              ).pushNamed(AppRoutes.artisanProfile, arguments: results[index]),
            ),
            childCount: results.length,
          ),
        ),
    ];
  }

  List<Widget> _buildHomeContent(
    List<ArtisanModel> artisans,
    bool isLoading,
    String? errorMessage,
    Color textColor,
    Color surfaceColor,
    Color primary,
    bool isDark,
  ) {
    return [
      SliverToBoxAdapter(
        child: SectionHeader(
          title: 'Trusted Workers Near You',
          actionLabel: 'View all',
          onAction: () => Navigator.of(
            context,
          ).pushNamed(AppRoutes.artisansAll, arguments: artisans),
          textColor: textColor,
          primary: primary,
        ),
      ),
      SliverToBoxAdapter(child: AppGaps.h8),
      SliverToBoxAdapter(
        child: isLoading
            ? _buildArtisansShimmer(surfaceColor, isDark)
            : errorMessage != null && artisans.isEmpty
            ? _buildArtisansOfflineCard(
                surfaceColor: surfaceColor,
                textColor: textColor,
                primary: primary,
                isOffline: true,
              )
            : artisans.isEmpty
            ? _buildArtisansOfflineCard(
                surfaceColor: surfaceColor,
                textColor: textColor,
                primary: primary,
                isOffline: false,
              )
            : TopArtisansSection(
                artisans: artisans,
                surfaceColor: surfaceColor,
                textColor: textColor,
                onArtisanTap: (artisan) => Navigator.of(
                  context,
                ).pushNamed(AppRoutes.artisanProfile, arguments: artisan),
                primary: primary,
                isDark: isDark,
              ),
      ),
    ];
  }

  Widget _buildArtisansOfflineCard({
    required Color surfaceColor,
    required Color textColor,
    required Color primary,
    required bool isOffline,
  }) {
    final hasSpecificCity =
        !isOffline &&
        _selectedLocation != ArtisanLocationHelper.allLocationsLabel;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(AppSpacing.custom16),
        border: Border.all(
          color: textColor.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isOffline
                  ? Icons.wifi_off_rounded
                  : hasSpecificCity
                  ? Icons.location_off_outlined
                  : Icons.engineering_outlined,
              color: primary,
              size: 24,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isOffline
                ? 'Unable to load nearby workers'
                : hasSpecificCity
                ? 'No workers in $_selectedLocation yet'
                : 'No workers available right now',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMediumBold(color: textColor),
          ),
          const SizedBox(height: 4),
          Text(
            isOffline
                ? 'Please check your internet connection and try again to see trusted workers near you.'
                : hasSpecificCity
                ? 'You can switch to All Locations to see verified workers in other cities.'
                : 'Pull down to refresh or check back shortly.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmallRegular(
              color: textColor.withValues(alpha: 0.65),
            ),
          ),
          if (isOffline) ...[
            AppGaps.h16,
            FilledButton.icon(
              onPressed: () {
                context.read<FeaturedArtisansCubit>().load();
                context.read<ServicesCubit>().load();
              },
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try Again'),
            ),
          ] else if (hasSpecificCity) ...[
            AppGaps.h16,
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _userPickedLocation = true;
                  _selectedLocation = ArtisanLocationHelper.allLocationsLabel;
                  ArtisanLocationHelper.selectedLocation =
                      ArtisanLocationHelper.allLocationsLabel;
                });
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: primary,
                side: BorderSide(color: primary.withValues(alpha: 0.5)),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.public_rounded, size: 18),
              label: const Text('View All Locations'),
            ),
          ],
        ],
      ),
    );
  }

  /// Skeleton loading placeholder shown while featured artisans are fetching.
  Widget _buildArtisansShimmer(Color surfaceColor, bool isDark) {
    final shimmerColor = isDark
        ? Colors.white.withOpacity(0.07)
        : Colors.black.withOpacity(0.06);
    return SizedBox(
      height: 200,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 3,
        itemBuilder: (_, __) => Container(
          width: AppSpacing.custom150,
          margin: const EdgeInsets.only(right: 12),
          decoration: BoxDecoration(
            color: shimmerColor,
            borderRadius: BorderRadius.circular(AppSpacing.custom18),
          ),
        ),
      ),
    );
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _filter = HomeFilter.empty;
    });
  }

  void _showFilterSheet() {
    final servicesCubit = context.read<ServicesCubit>();
    final servicesState = servicesCubit.state;
    final categoryNames = servicesState is ServicesLoaded
        ? servicesState.categories.map((c) => c.name).toList()
        : <String>[];
    final totalServicesCount = servicesState is ServicesLoaded
        ? servicesState.effectiveTotal
        : null;
    final currentCity = ArtisanLocationHelper.resolveCustomerCity(
      context,
      overrideLocation: _selectedLocation,
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.custom24),
        ),
      ),
      builder: (_) => FilterSheet(
        filter: _filter,
        primary: Theme.of(context).colorScheme.primary,
        categories: categoryNames,
        totalServicesCount: totalServicesCount,
        servicesCubit: servicesCubit,
        currentCity: currentCity,
        onApply: (updated) {
          setState(() => _filter = updated);
          Navigator.pop(context);
        },
        onReset: () {
          setState(() => _filter = HomeFilter.empty);
          Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> _showLocationPicker() async {
    final picked = await showCityAreaPickerSheet(
      context,
      currentLocation: _selectedLocation,
      title: 'Select Your Area',
      subtitle: 'See artisans in your area first (e.g. Lugbe, Abuja)',
      allowAllLocations: true,
    );
    if (picked != null && mounted) {
      final loc = picked.displayLabel;
      setState(() {
        _userPickedLocation = true;
        _selectedLocation = loc;
        ArtisanLocationHelper.selectedLocation = loc;
      });
    }
  }
}
