import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/core/utils/screen_util.dart';
import 'package:fix_connect_mobile/core/widgets/action_button.dart';
import 'package:fix_connect_mobile/features/bookings/data/models/booking_model.dart';
import 'package:fix_connect_mobile/features/bookings/domain/deposit_policy.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/widgets/milestone_escrow_cards.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/widgets/send_quote_sheet.dart';
import 'package:fix_connect_mobile/features/home/data/models/service_category_model.dart';
import 'package:fix_connect_mobile/features/home/domain/repositories/services_repository.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/services_cubit.dart';
import 'package:fix_connect_mobile/features/home/presentation/pages/services_all_page.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/service_category_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeServicesRepository implements ServicesRepository {
  _FakeServicesRepository(this.items);
  final List<ServiceCategoryModel> items;

  @override
  Future<Result<PaginatedServices>> getCategories({
    int page = 1,
    int limit = 20,
    String? search,
  }) async => Ok(
    PaginatedServices.fromList(
      items,
      page: page,
      limit: limit,
      total: items.length,
      hasNextPage: false,
    ),
  );
}

void main() {
  group('DepositPolicy calculations (uncapped materials advance)', () {
    test('releases full itemized materials advance and locks service fee', () {
      final calc = DepositPolicy.calculate(
        laborAmount: 10000,
        materialsAmount: 25000,
        requiresMaterialDeposit: true,
      );
      expect(calc.totalAmount, 35000);
      expect(calc.depositAmount, 25000);
      expect(calc.balanceAmount, 10000);
      expect(calc.depositPercent, 71);
      expect(calc.hasDeposit, isTrue);
    });

    test('service-fee-only job keeps 100% locked in escrow', () {
      final calc = DepositPolicy.calculate(
        laborAmount: 15000,
        materialsAmount: 0,
        requiresMaterialDeposit: false,
      );
      expect(calc.hasDeposit, isFalse);
      expect(calc.depositAmount, 0);
      expect(calc.balanceAmount, 15000);
      expect(calc.totalAmount, 15000);
    });

    test('zero service fee prevents materials advance', () {
      final calc = DepositPolicy.calculate(
        laborAmount: 0,
        materialsAmount: 10000,
        requiresMaterialDeposit: true,
      );
      expect(calc.hasDeposit, isFalse);
      expect(calc.depositAmount, 0);
    });
  });

  group('BookingModel JSON parsing (new & legacy backwards compatibility)', () {
    test('parses instant-deposit IN_PROGRESS booking with receipt prompt', () {
      final booking = BookingModel.fromJson({
        'id': 'b-101',
        'status': 'IN_PROGRESS',
        'scheduledDate': '2026-12-30T10:00:00.000Z',
        'timeSlot': '10:00 AM',
        'address': '12 Admiralty Way, Lekki',
        'totalAmount': 25000,
        'laborAmount': 15000,
        'materialsAmount': 10000,
        'depositAmount': 10000,
        'balanceAmount': 15000,
        'depositPercent': 40,
        'materialsDescription': '2 PVC pipes, gum, tap head',
        'allowCustomerMaterials': true,
        'customerProvidesMaterials': false,
        'depositStatus': 'RELEASED',
        'escrowProtected': true,
        'protectionClaimStatus': 'NONE',
        'artisanProfile': {
          'id': 'art-1',
          'specialty': 'Plumber',
          'user': {'firstName': 'Musa', 'lastName': 'Bello'},
        },
      });

      expect(booking.status, BookingStatus.inProgress);
      expect(booking.hasMaterialDeposit, isTrue);
      expect(booking.totalPrice, '₦25,000');
      expect(booking.formattedLabor, '₦15,000');
      expect(booking.formattedDeposit, '₦10,000');
      expect(booking.formattedBalance, '₦15,000');
      expect(booking.depositStatus, DepositStatus.released);
      expect(booking.needsMaterialProof, isTrue);
      expect(booking.canCustomerCancelFree, isFalse);
      expect(booking.canCustomerReport, isTrue);
    });

    test('parses legacy booking payload cleanly with zero deposit', () {
      final booking = BookingModel.fromJson({
        'id': 'b-legacy',
        'status': 'IN_PROGRESS',
        'scheduledDate': '2026-12-30T10:00:00.000Z',
        'timeSlot': '2:00 PM',
        'address': '5 Allen Ave, Ikeja',
        'quotedPrice': 18000,
        'artisanProfile': {
          'id': 'art-2',
          'specialty': 'Electrician',
          'user': {'firstName': 'Tunde', 'lastName': 'Ade'},
        },
      });

      expect(booking.status, BookingStatus.inProgress);
      expect(booking.hasMaterialDeposit, isFalse);
      expect(booking.totalPrice, '₦18,000');
      expect(booking.laborAmount, 18000);
      expect(booking.depositAmount, 0);
      expect(booking.balanceAmount, 18000);
      expect(booking.depositStatus, DepositStatus.none);
      expect(booking.needsMaterialProof, isFalse);
    });

    test('sets depositAmount to 0 when customerProvidesMaterials is true', () {
      final booking = BookingModel.fromJson({
        'id': 'b-self-mat',
        'status': 'CONFIRMED',
        'scheduledDate': '2026-12-30T10:00:00.000Z',
        'timeSlot': '9:00 AM',
        'address': 'Ikeja',
        'totalAmount': 15000,
        'laborAmount': 15000,
        'materialsAmount': 10000,
        'depositAmount': 10000,
        'customerProvidesMaterials': true,
        'artisanProfile': {
          'id': 'art-1',
          'specialty': 'Plumber',
          'user': {'firstName': 'Musa', 'lastName': 'Bello'},
        },
      });

      expect(booking.hasMaterialDeposit, isFalse);
      expect(booking.depositAmount, 0);
      expect(booking.depositStatus, DepositStatus.none);
      expect(booking.balanceAmount, 15000);
    });
  });

  group('Milestone Escrow & Standardized Button UI Widgets', () {
    BookingModel sampleActiveDepositBooking() => BookingModel(
      id: 'b-ui-1',
      artisanId: 'art-1',
      artisanName: 'Musa Bello',
      artisanSpecialty: 'Master Plumber',
      service: 'Plumbing',
      artisanInitials: 'MB',
      artisanBadgeColor: AppColors.cyprus,
      scheduledDate: DateTime(2026, 12, 30),
      timeSlot: '10:00 AM',
      address: '12 Admiralty Way, Lekki',
      totalPrice: '₦25,000',
      totalAmount: 25000,
      laborAmount: 15000,
      materialsAmount: 10000,
      depositAmount: 10000,
      balanceAmount: 15000,
      depositPercent: 40,
      materialsDescription: '2 PVC pipes, gum',
      depositStatus: DepositStatus.released,
      status: BookingStatus.inProgress,
    );

    testWidgets('ActionButton triggers onPressed and renders cleanly', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              ScreenUtil.init(context);
              return Scaffold(
                body: ActionButton(
                  label: 'Proceed to Payment',
                  icon: Icons.lock_rounded,
                  onPressed: () => tapped = true,
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Proceed to Payment'));
      expect(tapped, isTrue);
    });

    testWidgets(
      'MaterialProofSection renders Upload Receipt CTA for artisan',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return Scaffold(
                  body: MaterialProofSection(
                    booking: sampleActiveDepositBooking(),
                    isArtisanView: true,
                    surfaceColor: Colors.white,
                    textColor: AppColors.lightText,
                    primary: AppColors.cyprus,
                    onUploadTap: () {},
                  ),
                );
              },
            ),
          ),
        );

        expect(find.text('Upload Receipt'), findsOneWidget);
        expect(
          find.textContaining('already in your Available Balance'),
          findsOneWidget,
        );
      },
    );

    testWidgets('PriceBreakdownCard renders standardized terminology', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              ScreenUtil.init(context);
              return Scaffold(
                body: PriceBreakdownCard(
                  booking: sampleActiveDepositBooking(),
                  isArtisanView: false,
                  surfaceColor: Colors.white,
                  textColor: AppColors.lightText,
                  primary: AppColors.cyprus,
                ),
              );
            },
          ),
        ),
      );

      expect(find.text('Service Fee (Escrow)'), findsOneWidget);
      expect(find.text('Materials Advance'), findsOneWidget);
      expect(find.text('Escrow Balance (Service Fee)'), findsOneWidget);
    });

    testWidgets('SendQuoteSheet computes full uncapped materials advance', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              ScreenUtil.init(context);
              return Scaffold(
                body: SendQuoteSheet(
                  booking: sampleActiveDepositBooking().copyWith(
                    status: BookingStatus.pending,
                  ),
                  onQuoteSent: () {},
                ),
              );
            },
          ),
        ),
      );

      await tester.enterText(find.byType(TextField).first, '10000');
      await tester.pump();
      expect(find.text('Send Quote · ₦10,000'), findsOneWidget);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(1), '25000');
      await tester.pump();

      expect(find.text('Send Quote · ₦35,000'), findsOneWidget);
      expect(find.text('Materials Advance (paid upfront)'), findsOneWidget);
      expect(find.text('₦25,000'), findsOneWidget);
    });
  });

  group('Service Cards overflow resilience on narrow screens', () {
    final longCategories = const [
      ServiceCategoryModel(
        id: 'c1',
        name: 'Air Conditioning, Refrigeration & HVAC Maintenance',
        description:
            'Complete installation, gas refilling, compressor repair, and periodic servicing for homes and offices.',
        artisanCount: 120,
      ),
      ServiceCategoryModel(
        id: 'c2',
        name: 'Electrical Wiring & Solar Inverter Systems',
        description:
            'Full building wiring, fault tracing, distribution board upgrades, and inverter setup.',
        artisanCount: 45,
      ),
      ServiceCategoryModel(
        id: 'c3',
        name: 'Plumbing, Borehole & Drainage Engineering',
        description:
            'Leak repair, overhead tank installation, pump replacement, and bathroom remodeling.',
        artisanCount: 82,
      ),
    ];

    testWidgets('ServiceCategoryGrid has zero overflow with long titles on 320px width', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final cubit = ServicesCubit(_FakeServicesRepository(longCategories));
      await cubit.load();

      await tester.pumpWidget(
        BlocProvider<ServicesCubit>.value(
          value: cubit,
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const Scaffold(
                  body: SingleChildScrollView(
                    child: ServiceCategoryGrid(
                      primary: AppColors.cyprus,
                      textColor: AppColors.lightText,
                      surfaceColor: Colors.white,
                      isDark: false,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await cubit.close();
    });

    testWidgets('ServicesAllPage grid cards have zero overflow with long text on 320px width', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final cubit = ServicesCubit(_FakeServicesRepository(longCategories));
      await cubit.load();

      await tester.pumpWidget(
        BlocProvider<ServicesCubit>.value(
          value: cubit,
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const ServicesAllPage();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await cubit.close();
    });
  });
}
