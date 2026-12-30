import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/core/utils/screen_util.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/home/data/models/service_category_model.dart';
import 'package:fix_connect_mobile/features/home/domain/repositories/artisans_repository.dart';
import 'package:fix_connect_mobile/features/home/domain/repositories/services_repository.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/my_artisan_profile_cubit.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/services_cubit.dart';
import 'package:fix_connect_mobile/features/home/presentation/pages/edit_artisan_profile_sheet.dart';
import 'package:fix_connect_mobile/features/onboarding/artisan_setup/domain/repositories/artisan_setup_repository.dart';
import 'package:fix_connect_mobile/features/onboarding/artisan_setup/presentation/cubit/artisan_setup_cubit.dart';
import 'package:fix_connect_mobile/features/onboarding/artisan_setup/presentation/pages/artisan_setup_page.dart';
import 'package:fix_connect_mobile/features/profile/presentation/pages/artisan_verification_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeArtisanSetupRepo implements ArtisanSetupRepository {
  @override
  Future<Result<String>> createProfile({
    required String specialty,
    required String bio,
    required String location,
    required String responseTime,
    required Map<String, String?> weeklySchedule,
  }) async => const Ok('art-1');

  @override
  Future<Result<void>> setCategories(List<String> categoryIds) async =>
      const Ok(null);
}

class _FakeServicesRepo implements ServicesRepository {
  @override
  Future<Result<PaginatedServices>> getCategories({
    int page = 1,
    int limit = 20,
    String? search,
  }) async => Ok(PaginatedServices.fromList(const []));
}

class _FakeArtisansRepo implements ArtisansRepository {
  _FakeArtisansRepo(this.profile);
  final ArtisanModel profile;

  @override
  Future<Result<ArtisanModel>> getMyProfile() async => Ok(profile);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ArtisanModel _artisan({bool isVerified = false, String? kycStatus}) =>
    ArtisanModel(
      id: 'art-1',
      name: 'Musa Bello',
      specialty: 'Plumber',
      rating: 4.8,
      reviews: 4,
      isVerified: isVerified,
      isOnline: true,
      location: 'Lugbe, Abuja',
      bio: 'Experienced residential plumber.',
      kycStatus: kycStatus,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() async => sl.reset());

  testWidgets('ArtisanSetupPage does not show Starting price field', (
    tester,
  ) async {
    await sl.reset();
    sl.registerFactory<ArtisanSetupCubit>(
      () => ArtisanSetupCubit(_FakeArtisanSetupRepo()),
    );
    sl.registerFactory<ServicesCubit>(() => ServicesCubit(_FakeServicesRepo()));

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            ScreenUtil.init(context);
            return const ArtisanSetupPage(user: null);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Starting price'), findsNothing);
    expect(find.text('Specialty *'), findsOneWidget);
    expect(find.text('City & Area *'), findsOneWidget);
  });

  testWidgets('EditArtisanProfileSheet does not show Starting Price field', (
    tester,
  ) async {
    final profile = _artisan();
    final cubit = MyArtisanProfileCubit(_FakeArtisansRepo(profile));

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              ScreenUtil.init(context);
              return Scaffold(
                body: EditArtisanProfileSheet(artisan: profile),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Starting Price'), findsNothing);
    expect(find.text('Specialty'), findsOneWidget);
    expect(find.text('City & Area'), findsOneWidget);

    await cubit.close();
  });

  testWidgets(
    'ArtisanVerificationPage shows Skip buttons when unverified and pops back on Skip',
    (tester) async {
      await sl.reset();
      sl.registerLazySingleton<ArtisansRepository>(
        () => _FakeArtisansRepo(_artisan(isVerified: false)),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              ScreenUtil.init(context);
              return Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ArtisanVerificationPage(),
                      ),
                    ),
                    child: const Text('Open KYC'),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Open KYC'));
      await tester.pumpAndSettle();

      expect(find.text('Verify Your ID'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(find.text('Open KYC'), findsOneWidget);
    },
  );

  testWidgets(
    'ArtisanVerificationPage routes to Home when top-right Skip tapped as root route',
    (tester) async {
      await sl.reset();
      sl.registerLazySingleton<ArtisansRepository>(
        () => _FakeArtisansRepo(_artisan(isVerified: false)),
      );

      await tester.pumpWidget(
        MaterialApp(
          routes: {
            AppRoutes.home: (_) => const Scaffold(body: Text('Artisan Home')),
          },
          home: Builder(
            builder: (context) {
              ScreenUtil.init(context);
              return const ArtisanVerificationPage();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Skip for now'), findsNothing);
      expect(find.text('Skip'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(find.text('Artisan Home'), findsOneWidget);
    },
  );
}
