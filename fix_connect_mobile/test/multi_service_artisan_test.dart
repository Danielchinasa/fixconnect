import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/core/constants/api_constants.dart';
import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/core/network/token_storage.dart';
import 'package:fix_connect_mobile/core/utils/screen_util.dart';
import 'package:fix_connect_mobile/features/bookings/data/datasources/booking_remote_datasource.dart';
import 'package:fix_connect_mobile/features/bookings/data/models/booking_model.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/cubit/booking_cubit.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/pages/booking_detail_page.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/pages/booking_flow_page.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/widgets/artisan_order_card.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/widgets/booking_card.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/widgets/send_quote_sheet.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/home/data/models/service_category_model.dart';
import 'package:fix_connect_mobile/features/home/domain/repositories/artisans_repository.dart';
import 'package:fix_connect_mobile/features/home/domain/repositories/services_repository.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/my_artisan_profile_cubit.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/services_cubit.dart';
import 'package:fix_connect_mobile/features/home/presentation/pages/manage_artisan_categories_sheet.dart';
import 'package:fix_connect_mobile/features/home/presentation/pages/services_all_page.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/artisan/artisan_work_samples_section.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/artisan_card.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/profile/profile_hero_header.dart';
import 'package:fix_connect_mobile/features/onboarding/artisan_setup/domain/repositories/artisan_setup_repository.dart';
import 'package:fix_connect_mobile/features/onboarding/artisan_setup/presentation/cubit/artisan_setup_cubit.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/cubit/auth_cubit.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/entities/user_entity.dart';
import 'package:fix_connect_mobile/features/profile/data/models/saved_address.dart';
import 'package:fix_connect_mobile/features/profile/domain/repositories/address_repository.dart';
import 'package:fix_connect_mobile/features/profile/presentation/cubit/address_cubit.dart';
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

class _FakeArtisanSetupRepository implements ArtisanSetupRepository {
  List<String>? lastCategoryIds;

  @override
  Future<Result<String>> createProfile({
    required String specialty,
    required String bio,
    required String location,
    required String responseTime,
    required Map<String, String?> weeklySchedule,
  }) async => const Ok('art-1');

  @override
  Future<Result<void>> setCategories(List<String> categoryIds) async {
    lastCategoryIds = List<String>.from(categoryIds);
    return const Ok(null);
  }
}

class _FakeArtisansRepository implements ArtisansRepository {
  _FakeArtisansRepository(this.profile);
  ArtisanModel profile;
  List<String>? lastUpdatedCategoryIds;

  @override
  Future<Result<ArtisanModel>> getMyProfile() async => Ok(profile);

  @override
  Future<Result<void>> updateMyCategories(List<String> categoryIds) async {
    lastUpdatedCategoryIds = List<String>.from(categoryIds);
    return const Ok(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBookingRemoteDataSource implements BookingRemoteDataSource {
  String? capturedCategoryId;
  String? capturedDescription;

  @override
  Future<void> createBooking({
    required String artisanProfileId,
    required String categoryId,
    required String serviceDescription,
    required String scheduledDate,
    required String timeSlot,
    required String address,
    String? notes,
    List<String> imagePaths = const [],
  }) async {
    capturedCategoryId = categoryId;
    capturedDescription = serviceDescription;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAddressRepository implements AddressRepository {
  _FakeAddressRepository(this.addresses);
  final List<SavedAddress> addresses;

  @override
  Future<Result<List<SavedAddress>>> getAddresses() async => Ok(addresses);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTokenStorage implements TokenStorage {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const hairStylist = ServiceCategoryModel(
    id: 'cat-hair',
    name: 'Hair Stylist',
    description: 'Braiding, cuts, styling & treatments',
  );
  const nailTech = ServiceCategoryModel(
    id: 'cat-nail',
    name: 'Nail Tech',
    description: 'Manicures, pedicures & acrylics',
  );
  const makeupArtist = ServiceCategoryModel(
    id: 'cat-makeup',
    name: 'Makeup Artist',
    description: 'Bridal & event glam',
  );
  const barber = ServiceCategoryModel(
    id: 'cat-barber',
    name: 'Barber',
    description: 'Fades & grooming',
  );
  const allCategories = [hairStylist, nailTech, makeupArtist, barber];

  ArtisanModel sampleArtisan({
    List<ServiceCategoryModel> categories = const [hairStylist, nailTech],
  }) => ArtisanModel(
    id: 'art-beauty-1',
    name: 'Amaka Obi',
    specialty: 'Beauty Specialist',
    rating: 4.9,
    reviews: 28,
    startingPrice: '₦8,000',
    isVerified: true,
    isOnline: true,
    location: 'Lekki, Lagos',
    phone: '+2348012345678',
    categories: categories,
  );

  group('ArtisanModel multi-service helpers', () {
    test('maxCategories is 3 and servicesSummary joins all categories', () {
      expect(ArtisanModel.maxCategories, 3);
      expect(sampleArtisan().servicesSummary, 'Hair Stylist, Nail Tech');
      expect(
        sampleArtisan(categories: const []).servicesSummary,
        'Beauty Specialist',
      );
    });
  });

  group('ArtisanSetupCubit.setCategories validation', () {
    test('allows up to 3 unique categories and deduplicates duplicates', () async {
      final repo = _FakeArtisanSetupRepository();
      final cubit = ArtisanSetupCubit(repo);

      await cubit.setCategories([
        'cat-hair',
        'cat-nail',
        'cat-hair',
        'cat-makeup',
      ]);

      expect(cubit.state, isA<ArtisanSetupComplete>());
      expect(repo.lastCategoryIds, ['cat-hair', 'cat-nail', 'cat-makeup']);
      await cubit.close();
    });

    test('rejects empty selection without calling repository', () async {
      final repo = _FakeArtisanSetupRepository();
      final cubit = ArtisanSetupCubit(repo);

      await cubit.setCategories([]);

      expect(cubit.state, isA<ArtisanSetupError>());
      expect(repo.lastCategoryIds, isNull);
      await cubit.close();
    });

    test('rejects more than 3 unique categories without calling repository', () async {
      final repo = _FakeArtisanSetupRepository();
      final cubit = ArtisanSetupCubit(repo);

      await cubit.setCategories([
        'cat-hair',
        'cat-nail',
        'cat-makeup',
        'cat-barber',
      ]);

      expect(cubit.state, isA<ArtisanSetupError>());
      expect(repo.lastCategoryIds, isNull);
      await cubit.close();
    });
  });

  group('MyArtisanProfileCubit.updateCategories validation', () {
    test('accepts up to 3 categories and sends all IDs', () async {
      final repo = _FakeArtisansRepository(sampleArtisan());
      final cubit = MyArtisanProfileCubit(repo);
      await cubit.load();

      await cubit.updateCategories(['cat-hair', 'cat-nail', 'cat-makeup']);

      expect(repo.lastUpdatedCategoryIds, [
        'cat-hair',
        'cat-nail',
        'cat-makeup',
      ]);
      expect(cubit.state, isA<MyArtisanProfileLoaded>());
      await cubit.close();
    });

    test('rejects more than 3 categories and emits update error', () async {
      final repo = _FakeArtisansRepository(sampleArtisan());
      final cubit = MyArtisanProfileCubit(repo);
      await cubit.load();

      await cubit.updateCategories([
        'cat-hair',
        'cat-nail',
        'cat-makeup',
        'cat-barber',
      ]);

      expect(cubit.state, isA<MyArtisanProfileUpdateError>());
      expect(repo.lastUpdatedCategoryIds, isNull);
      await cubit.close();
    });
  });

  group('ManageArtisanCategoriesSheet multi-select UI', () {
    testWidgets(
      'pre-selects existing services, caps at 3, shows notice on 4th tap, and saves all selected IDs',
      (tester) async {
        final artisan = sampleArtisan(categories: const [hairStylist, nailTech]);
        final artisansRepo = _FakeArtisansRepository(artisan);
        final profileCubit = MyArtisanProfileCubit(artisansRepo);
        await profileCubit.load();
        final servicesCubit = ServicesCubit(
          _FakeServicesRepository(allCategories),
        );
        await servicesCubit.load();

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<MyArtisanProfileCubit>.value(value: profileCubit),
              BlocProvider<ServicesCubit>.value(value: servicesCubit),
            ],
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  ScreenUtil.init(context);
                  return Scaffold(
                    body: ManageArtisanCategoriesSheet(artisan: artisan),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Pre-selected Hair Stylist + Nail Tech
        expect(find.text('2/3 selected · Choose up to 3'), findsOneWidget);
        expect(find.text('Save 2 Services'), findsOneWidget);

        // Select 3rd service: Makeup Artist
        await tester.tap(find.text('Makeup Artist'));
        await tester.pumpAndSettle();
        expect(find.text('3/3 selected · Choose up to 3'), findsOneWidget);
        expect(find.text('Save 3 Services'), findsOneWidget);

        // Try selecting 4th service: Barber -> stays at 3 and shows limit notice
        await tester.tap(find.text('Barber'));
        await tester.pumpAndSettle();
        expect(find.text('3/3 selected · Choose up to 3'), findsOneWidget);
        expect(
          find.textContaining('Maximum of 3 services reached'),
          findsOneWidget,
        );

        // Save -> confirm dialog shows Confirm Services -> tap Confirm
        await tester.tap(find.text('Save 3 Services'));
        await tester.pumpAndSettle();
        expect(find.text('Confirm Services'), findsOneWidget);

        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();

        expect(artisansRepo.lastUpdatedCategoryIds, [
          'cat-hair',
          'cat-nail',
          'cat-makeup',
        ]);

        await profileCubit.close();
        await servicesCubit.close();
      },
    );
  });

  group('Multi-service display & customer booking selection', () {
    testWidgets('ArtisanCard & ProfileHeroHeader render 3 services without overflow on 320px width', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final artisan = sampleArtisan(
        categories: const [hairStylist, nailTech, makeupArtist],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              ScreenUtil.init(context);
              return Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      SizedBox(
                        height: 376,
                        child: ProfileHeroHeader(
                          artisan: artisan,
                          onAvatarTap: () {},
                        ),
                      ),
                      const SizedBox(height: 16),
                      ArtisanCard(
                        artisan: artisan,
                        surfaceColor: Colors.white,
                        textColor: AppColors.lightText,
                        primary: AppColors.cyprus,
                        isDark: false,
                        onTap: () {},
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Hair Stylist, Nail Tech, Makeup Artist · Lekki, Lagos'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'BookingFlowPage lets customer choose Nail Tech when artisan offers Hair Stylist and Nail Tech',
      (tester) async {
        tester.view.physicalSize = const Size(420, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final bookingDs = _FakeBookingRemoteDataSource();
        final bookingCubit = BookingCubit(bookingDs);
        final addressCubit = AddressCubit(
          _FakeAddressRepository([
            const SavedAddress(
              id: 'addr-1',
              label: 'Home',
              address: '12 Admiralty Way',
              city: 'Lekki',
              state: 'Lagos',
              isDefault: true,
            ),
          ]),
        );
        await addressCubit.load();

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<BookingCubit>.value(value: bookingCubit),
              BlocProvider<AddressCubit>.value(value: addressCubit),
            ],
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  ScreenUtil.init(context);
                  return BookingFlowPage(
                    artisan: sampleArtisan(
                      categories: const [hairStylist, nailTech],
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Step 0: pick first date and 10:00 AM
        await tester.tap(find.text('${DateTime.now().day}').first);
        await tester.tap(find.text('10:00 AM'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 1: service picker is shown for multi-service artisan
        expect(find.text('Which service do you need?'), findsOneWidget);
        expect(find.text('Hair Stylist'), findsOneWidget);
        expect(find.text('Nail Tech'), findsOneWidget);

        // Pick Nail Tech, enter notes, select address
        await tester.tap(find.text('Nail Tech'));
        await tester.enterText(
          find.byType(TextField).first,
          'Acrylic manicure set',
        );
        await tester.ensureVisible(find.text('Home'));
        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 2 (pre-order): summary displays Service -> Nail Tech,
        // and does NOT expose artisan phone before the order is placed.
        expect(find.text('Service'), findsOneWidget);
        expect(find.text('Nail Tech'), findsOneWidget);
        expect(find.text('+2348012345678'), findsNothing);

        await tester.tap(find.text('Send Request'));
        await tester.pumpAndSettle();

        expect(bookingDs.capturedCategoryId, 'cat-nail');
        expect(bookingDs.capturedDescription, 'Acrylic manicure set');

        // Post-order confirmation sheet reveals the artisan phone number.
        expect(find.text('Request Sent!'), findsOneWidget);
        expect(find.text('+2348012345678'), findsOneWidget);

        await bookingCubit.close();
        await addressCubit.close();
      },
    );
  });

  group('Customer work samples display & parsing', () {
    test('ArtisanModel parses workSamples with absolute and relative URLs', () {
      final model = ArtisanModel.fromJson({
        'id': 'art-ws-1',
        'specialty': 'Hair Stylist',
        'workSamples': [
          {
            'id': 'ws-1',
            'imageUrl': 'https://cdn.example.com/braids.jpg',
            'caption': 'Knotless braids',
          },
          {
            'id': 'ws-2',
            'imageUrl': 'uploads/work-samples/nails.jpg',
          },
        ],
      });

      expect(model.workSamples, hasLength(2));
      expect(
        model.workSamples[0].imageUrl,
        'https://cdn.example.com/braids.jpg',
      );
      expect(model.workSamples[0].caption, 'Knotless braids');
      expect(
        model.workSamples[1].imageUrl,
        '${Uri.parse(ApiConstants.baseUrl).origin}/uploads/work-samples/nails.jpg',
      );

      final roundTrip = ArtisanModel.fromJson(model.toJson());
      expect(roundTrip.workSamples, hasLength(2));
      expect(roundTrip.workSamples[0].imageUrl, model.workSamples[0].imageUrl);
    });

    testWidgets('ArtisanWorkSamplesSection renders uploaded images and empty state', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              ScreenUtil.init(context);
              return const Scaffold(
                body: ArtisanWorkSamplesSection(samples: []),
              );
            },
          ),
        ),
      );
      expect(find.text('No work samples uploaded yet.'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              ScreenUtil.init(context);
              return const Scaffold(
                body: SingleChildScrollView(
                  child: ArtisanWorkSamplesSection(
                    samples: [
                      WorkSampleItem(
                        id: 'ws-1',
                        imageUrl: 'https://example.com/sample1.jpg',
                        caption: 'Box braids',
                      ),
                      WorkSampleItem(
                        id: 'ws-2',
                        imageUrl: 'https://example.com/sample2.jpg',
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Work Samples (2)'), findsOneWidget);
      expect(find.text('Box braids'), findsOneWidget);
      expect(find.byType(Image), findsNWidgets(2));
    });
  });

  group('Booking phone numbers (customer & artisan apps)', () {
    test('BookingModel.fromJson parses artisanPhone and customerPhone', () {
      final booking = BookingModel.fromJson({
        'id': 'b-phone-1',
        'status': 'CONFIRMED',
        'scheduledDate': '2026-12-30T10:00:00.000Z',
        'timeSlot': '11:00 AM',
        'address': '12 Admiralty Way, Lekki',
        'totalAmount': 20000,
        'artisanProfile': {
          'id': 'art-1',
          'specialty': 'Hair Stylist',
          'user': {
            'firstName': 'Amaka',
            'lastName': 'Obi',
            'phone': '+2348012345678',
          },
        },
        'customer': {
          'firstName': 'Chidi',
          'lastName': 'Eze',
          'phone': '+2348098765432',
        },
      });

      expect(booking.artisanPhone, '+2348012345678');
      expect(booking.customerPhone, '+2348098765432');
      expect(booking.copyWith(status: BookingStatus.inProgress).artisanPhone, '+2348012345678');
      expect(booking.copyWith(status: BookingStatus.inProgress).customerPhone, '+2348098765432');
    });

    testWidgets(
      'BookingCard, ArtisanOrderCard, SendQuoteSheet, and BookingDetailPage show counterpart phone numbers',
      (tester) async {
        final booking = BookingModel(
          id: 'b-phone-ui',
          artisanId: 'art-1',
          artisanName: 'Amaka Obi',
          artisanSpecialty: 'Hair Stylist',
          service: 'Hair Stylist',
          artisanInitials: 'AO',
          artisanBadgeColor: AppColors.cyprus,
          artisanPhone: '+2348012345678',
          customerName: 'Chidi Eze',
          customerInitials: 'CE',
          customerPhone: '+2348098765432',
          scheduledDate: DateTime(2026, 12, 30),
          timeSlot: '11:00 AM',
          address: '12 Admiralty Way, Lekki',
          totalPrice: '₦20,000',
          totalAmount: 20000,
          laborAmount: 20000,
          status: BookingStatus.pending,
        );

        // Customer booking card shows artisan phone; artisan order card shows customer phone
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return Scaffold(
                  body: SingleChildScrollView(
                    child: Column(
                      children: [
                        BookingCard(
                          booking: booking,
                          textColor: AppColors.lightText,
                          surfaceColor: Colors.white,
                          isDark: false,
                        ),
                        ArtisanOrderCard(
                          booking: booking,
                          textColor: AppColors.lightText,
                          surfaceColor: Colors.white,
                          isDark: false,
                        ),
                        SendQuoteSheet(booking: booking, onQuoteSent: () {}),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('+2348012345678'), findsOneWidget);
        expect(find.text('+2348098765432'), findsNWidgets(2));

        // BookingDetailPage in customer mode shows artisan phone
        final customerAuth = AuthCubit(_FakeTokenStorage())
          ..logIn(
            const UserEntity(
              id: 'cust-1',
              name: 'Chidi Eze',
              email: 'chidi@example.com',
              phone: '+2348098765432',
              role: UserRole.customer,
            ),
          );
        await tester.pumpWidget(
          BlocProvider<AuthCubit>.value(
            value: customerAuth,
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  ScreenUtil.init(context);
                  return BookingDetailPage(booking: booking);
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('+2348012345678'), findsOneWidget);
        expect(find.byIcon(Icons.call_rounded), findsOneWidget);
        await customerAuth.close();

        // BookingDetailPage in artisan mode shows customer phone
        final artisanAuth = AuthCubit(_FakeTokenStorage())
          ..logIn(
            const UserEntity(
              id: 'art-user-1',
              name: 'Amaka Obi',
              email: 'amaka@example.com',
              phone: '+2348012345678',
              role: UserRole.artisan,
            ),
          );
        await tester.pumpWidget(
          BlocProvider<AuthCubit>.value(
            value: artisanAuth,
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  ScreenUtil.init(context);
                  return BookingDetailPage(booking: booking);
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('+2348098765432'), findsOneWidget);
        expect(find.byIcon(Icons.call_rounded), findsOneWidget);
        await artisanAuth.close();
      },
    );

    testWidgets('Cancelled booking hides artisan phone on BookingCard', (
      tester,
    ) async {
      final cancelledBooking = BookingModel(
        id: 'b-cancelled',
        artisanId: 'art-1',
        artisanName: 'Amaka Obi',
        artisanSpecialty: 'Hair Stylist',
        service: 'Hair Stylist',
        artisanInitials: 'AO',
        artisanBadgeColor: AppColors.cyprus,
        artisanPhone: '+2348012345678',
        scheduledDate: DateTime(2026, 12, 30),
        timeSlot: '11:00 AM',
        address: '12 Admiralty Way, Lekki',
        totalPrice: '₦20,000',
        status: BookingStatus.cancelled,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              ScreenUtil.init(context);
              return Scaffold(
                body: BookingCard(
                  booking: cancelledBooking,
                  textColor: AppColors.lightText,
                  surfaceColor: Colors.white,
                  isDark: false,
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('+2348012345678'), findsNothing);
    });
  });

  group('ServicesAllPage sticky search bar', () {
    testWidgets('search bar remains pinned near top while scrolling services', (
      tester,
    ) async {
      final manyCategories = List.generate(
        14,
        (i) => ServiceCategoryModel(
          id: 'cat-$i',
          name: 'Service Category $i',
          description: 'Description for service $i',
          artisanCount: 15,
        ),
      );
      final servicesCubit = ServicesCubit(
        _FakeServicesRepository(manyCategories),
      );
      await servicesCubit.load();

      await tester.pumpWidget(
        BlocProvider<ServicesCubit>.value(
          value: servicesCubit,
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

      final searchField = find.byType(TextField);
      expect(searchField, findsOneWidget);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await tester.pumpAndSettle();

      expect(searchField, findsOneWidget);
      final rect = tester.getRect(searchField);
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.bottom, lessThan(200));
      expect(tester.takeException(), isNull);

      await servicesCubit.close();
    });
  });
}
