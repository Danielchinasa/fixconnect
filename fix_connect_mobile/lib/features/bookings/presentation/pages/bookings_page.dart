import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/features/bookings/data/models/booking_model.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/cubit/my_bookings_cubit.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/widgets/booking_actions_sheets.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/widgets/booking_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// 📚 CONCEPT: Nested TabBar inside IndexedStack
//
// The outer IndexedStack (in HomePage) tracks which bottom-nav tab is active.
// BookingsPage itself uses a SECOND TabController for Upcoming/Done/Cancelled.
// This is perfectly fine — Flutter supports nested tab controllers as long as
// each controller is owned by its own State and disposed when the widget is removed.
//
// SingleTickerProviderStateMixin — provides a single "ticker" (animation clock)
// required by TabController for driving tab-switching animations.
class BookingsPage extends StatefulWidget {
  const BookingsPage({super.key});

  @override
  State<BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends State<BookingsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<BookingModel> _bookings(MyBookingsState state) =>
      state is MyBookingsLoaded ? state.bookings : [];

  List<BookingModel> _upcoming(MyBookingsState state) => _bookings(state)
      .where(
        (b) =>
            b.status == BookingStatus.pending ||
            b.status == BookingStatus.quoteSent ||
            b.status == BookingStatus.confirmed ||
            b.status == BookingStatus.inProgress ||
            b.status == BookingStatus.pendingConfirmation ||
            b.status == BookingStatus.disputed,
      )
      .toList();

  List<BookingModel> _completed(MyBookingsState state) => _bookings(
    state,
  ).where((b) => b.status == BookingStatus.completed).toList();

  List<BookingModel> _cancelled(MyBookingsState state) => _bookings(state)
      .where(
        (b) =>
            b.status == BookingStatus.cancelled ||
            b.status == BookingStatus.declined,
      )
      .toList();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    context.read<MyBookingsCubit>().load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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

    return BlocBuilder<MyBookingsCubit, MyBookingsState>(
      builder: (context, state) {
        final upcoming = _upcoming(state);
        final completed = _completed(state);
        final cancelled = _cancelled(state);
        final isLoading = state is MyBookingsLoading;
        final error = state is MyBookingsError ? state.message : null;

        return SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ─── Page title ──────────────────────────────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.custom16,
                  AppSpacing.custom16,
                  AppSpacing.custom16,
                  AppSpacing.custom8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'My Bookings',
                      style: theme.textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.sand : primary,
                      ),
                    ),
                    Text(
                      'Track your requests, prices, and jobs',
                      style: AppTextStyles.bodySmallRegular(
                        color: textColor.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),

              // ─── Pill-style TabBar ──────────────────────────────────
              Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.custom16),
                child: Container(
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(AppSpacing.custom12),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicator: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(AppSpacing.custom12),
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    labelColor: isDark
                        ? AppColors.darkBackground
                        : Colors.white,
                    unselectedLabelColor: textColor.withValues(alpha: 0.55),
                    labelStyle: AppTextStyles.bodySmallSemibold(),
                    unselectedLabelStyle: AppTextStyles.bodySmallRegular(),
                    tabs: [
                      _TabLabel(label: 'Active', count: upcoming.length),
                      _TabLabel(label: 'Done', count: completed.length),
                      _TabLabel(label: 'Cancelled', count: cancelled.length),
                    ],
                  ),
                ),
              ),

              AppGaps.h16,

              // ─── Tab body ────────────────────────────────────────────
              Expanded(
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: 48,
                              color: primary.withValues(alpha: 0.4),
                            ),
                            AppGaps.h8,
                            Text(
                              error,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodyMediumRegular(
                                color: textColor.withValues(alpha: 0.55),
                              ),
                            ),
                            AppGaps.h16,
                            TextButton(
                              onPressed: () =>
                                  context.read<MyBookingsCubit>().load(),
                              child: Text(
                                'Retry',
                                style: AppTextStyles.bodyMediumSemibold(
                                  color: primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _BookingList(
                            bookings: upcoming,
                            textColor: textColor,
                            surfaceColor: surfaceColor,
                            isDark: isDark,
                            emptyMessage: 'No upcoming bookings',
                            emptyIcon: Icons.calendar_today_outlined,
                            primary: primary,
                          ),
                          _BookingList(
                            bookings: completed,
                            textColor: textColor,
                            surfaceColor: surfaceColor,
                            isDark: isDark,
                            emptyMessage: 'No completed bookings yet',
                            emptyIcon: Icons.check_circle_outline_rounded,
                            primary: primary,
                          ),
                          _BookingList(
                            bookings: cancelled,
                            textColor: textColor,
                            surfaceColor: surfaceColor,
                            isDark: isDark,
                            emptyMessage: 'No cancelled bookings',
                            emptyIcon: Icons.cancel_outlined,
                            primary: primary,
                          ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Private: Tab label with count badge ─────────────────────────────────
class _TabLabel extends StatelessWidget {
  final String label;
  final int count;
  const _TabLabel({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label),
          if (count > 0) ...[
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Private: List of booking cards, or empty state ──────────────────────
class _BookingList extends StatelessWidget {
  final List<BookingModel> bookings;
  final Color textColor;
  final Color surfaceColor;
  final Color primary;
  final bool isDark;
  final String emptyMessage;
  final IconData emptyIcon;

  const _BookingList({
    required this.bookings,
    required this.textColor,
    required this.surfaceColor,
    required this.isDark,
    required this.emptyMessage,
    required this.emptyIcon,
    required this.primary,
  });

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MyBookingsCubit>();

    if (bookings.isEmpty) {
      return RefreshIndicator(
        color: primary,
        onRefresh: () => cubit.load(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.5,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      emptyIcon,
                      size: 56,
                      color: primary.withValues(alpha: 0.3),
                    ),
                    AppGaps.h16,
                    Text(
                      emptyMessage,
                      style: AppTextStyles.bodyMediumRegular(
                        color: textColor.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: primary,
      onRefresh: () => cubit.load(),
      child: ListView.separated(
        // Extra bottom padding = nav bar (~60) + system home indicator
        padding: EdgeInsets.only(
          top: 4,
          bottom: MediaQuery.of(context).padding.bottom + 72,
        ),
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        itemCount: bookings.length,
        separatorBuilder: (_, __) => SizedBox(height: AppSpacing.custom4),
        itemBuilder: (context, index) {
          final b = bookings[index];
          return BookingCard(
            booking: b,
            textColor: textColor,
            surfaceColor: surfaceColor,
            isDark: isDark,
            onTap: () async {
              await Navigator.of(
                context,
              ).pushNamed(AppRoutes.bookingDetail, arguments: b);
              if (context.mounted) cubit.load();
            },
            onCancel: () async {
              final ok = await showCancelBookingSheet(context, b);
              if (ok && context.mounted) cubit.load();
            },
            onReport: () async {
              final ok = await showReportArtisanSheet(context, b);
              if (ok && context.mounted) cubit.load();
            },
          );
        },
      ),
    );
  }
}
