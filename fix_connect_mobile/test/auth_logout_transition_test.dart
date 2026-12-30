import 'package:dio/dio.dart';
import 'package:fix_connect_mobile/app/app.dart';
import 'package:fix_connect_mobile/app/app_config.dart';
import 'package:fix_connect_mobile/app/theme/theme_cubit.dart';
import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/core/network/token_storage.dart';
import 'package:fix_connect_mobile/features/bookings/data/datasources/booking_remote_datasource.dart';
import 'package:fix_connect_mobile/features/bookings/data/models/booking_model.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/cubit/artisan_orders_cubit.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/cubit/my_bookings_cubit.dart';
import 'package:fix_connect_mobile/features/earnings/data/models/earnings_models.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/home/data/models/review_model.dart';
import 'package:fix_connect_mobile/features/home/data/models/service_category_model.dart';
import 'package:fix_connect_mobile/features/home/domain/repositories/artisans_repository.dart';
import 'package:fix_connect_mobile/features/home/domain/repositories/services_repository.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/featured_artisans_cubit.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/my_artisan_profile_cubit.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/services_cubit.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/cubit/auth_cubit.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/entities/user_entity.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/repositories/auth_repository.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/usecases/login_usecase.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/usecases/send_otp_usecase.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/usecases/signup_usecase.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/presentation/blocs/login_bloc.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/presentation/blocs/signup_bloc.dart';
import 'package:fix_connect_mobile/features/profile/data/models/my_review.dart';
import 'package:fix_connect_mobile/features/profile/data/models/saved_address.dart';
import 'package:fix_connect_mobile/features/profile/domain/repositories/address_repository.dart';
import 'package:fix_connect_mobile/features/profile/domain/repositories/profile_repository.dart';
import 'package:fix_connect_mobile/features/profile/domain/repositories/reviews_repository.dart';
import 'package:fix_connect_mobile/features/profile/domain/usecases/get_me_usecase.dart';
import 'package:fix_connect_mobile/features/profile/presentation/cubit/address_cubit.dart';
import 'package:fix_connect_mobile/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:fix_connect_mobile/features/profile/presentation/cubit/reviews_cubit.dart';
import 'package:fix_connect_mobile/features/profile/presentation/cubit/stats_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTokenStorage extends TokenStorage {
  _FakeTokenStorage({this.hasTok = false, this.role = 'ARTISAN'})
    : super(const FlutterSecureStorage());
  bool hasTok;
  final String role;

  @override
  Future<bool> hasToken() async => hasTok;

  @override
  Future<Map<String, dynamic>?> getUser() async => hasTok
      ? {
          'id': 'u1',
          'email': 'pro@example.com',
          'firstName': 'Musa',
          'lastName': 'Bello',
          'phone': '08012345678',
          'role': role,
        }
      : null;

  @override
  Future<void> clear() async {
    hasTok = false;
  }
}

class _SpyArtisansRepo implements ArtisansRepository {
  int earningsCalls = 0;
  int withdrawalsCalls = 0;
  int payoutAccountCalls = 0;

  static const sample = ArtisanModel(
    id: 'art-1',
    name: 'Musa Bello',
    specialty: 'Plumber',
    rating: 4.9,
    reviews: 12,
    startingPrice: '₦5,000',
    isVerified: true,
    isOnline: true,
    location: 'Wuse, Abuja',
    bio: 'Experienced plumber',
  );

  @override
  Future<Result<List<ArtisanModel>>> getFeatured() async => const Ok([sample]);

  @override
  Future<Result<ArtisanModel>> getMyProfile() async => const Ok(sample);

  @override
  Future<Result<ArtisanEarnings>> getEarnings() async {
    earningsCalls++;
    return const Ok(
      ArtisanEarnings(
        availableBalance: 25000,
        pendingEscrow: 10000,
        totalEarned: 100000,
      ),
    );
  }

  @override
  Future<Result<PayoutBankAccount>> getPayoutAccount() async {
    payoutAccountCalls++;
    return const Ok(
      PayoutBankAccount(bankName: '', accountNumber: '', accountName: ''),
    );
  }

  @override
  Future<Result<List<WithdrawalRecord>>> getWithdrawals() async {
    withdrawalsCalls++;
    return const Ok([]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SpyProfileRepo implements ProfileRepository {
  _SpyProfileRepo({this.role = UserRole.artisan});
  final UserRole role;
  int getMeCalls = 0;

  @override
  Future<Result<UserEntity>> getMe() async {
    getMeCalls++;
    return Ok(
      UserEntity(
        id: 'u1',
        email: 'pro@example.com',
        name: 'Musa Bello',
        phone: '08012345678',
        role: role,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeServicesRepo implements ServicesRepository {
  @override
  Future<Result<PaginatedServices>> getCategories({
    int page = 1,
    int limit = 20,
    String? search,
  }) async => Ok(PaginatedServices.fromList(const []));
}

class _FakeBookingDs implements BookingRemoteDataSource {
  @override
  Future<List<BookingModel>> getMyBookings() async => const [];

  @override
  Future<List<BookingModel>> getArtisanBookings() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAddressRepo implements AddressRepository {
  @override
  Future<Result<List<SavedAddress>>> getAddresses() async => const Ok([]);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeReviewsRepo implements ReviewsRepository {
  @override
  Future<Result<List<ReviewModel>>> getArtisanReviews(String artisanId) async =>
      const Ok([]);
  @override
  Future<Result<List<MyReview>>> getMyReviews() async => const Ok([]);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthRepo implements AuthRepository {
  @override
  Future<Result<void>> logout() async => const Ok(null);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pumpFramesAssertNoError(WidgetTester tester) async {
  for (int i = 0; i < 25; i++) {
    await tester.pump(const Duration(milliseconds: 25));
    expect(find.byType(ErrorWidget), findsNothing);
    final err = tester.takeException();
    if (err != null) {
      fail('Unexpected exception on frame $i: $err');
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() async {
    AppConfig.setFlavor(AppFlavor.customer);
    await sl.reset();
  });

  testWidgets(
    'Artisan logout transitions to LoginPage with zero ErrorWidgets and zero post-logout 401 refetches',
    (tester) async {
      AppConfig.setFlavor(AppFlavor.artisan);
      SharedPreferences.setMockInitialValues({'has_seen_onboarding': true});

      await sl.reset();
      final artisansRepo = _SpyArtisansRepo();
      final profileRepo = _SpyProfileRepo(role: UserRole.artisan);
      final authRepo = _FakeAuthRepo();

      sl.registerFactory<LoginBloc>(
        () => LoginBloc(loginUseCase: LoginUseCase(authRepo)),
      );
      sl.registerFactory<SignupBloc>(
        () => SignupBloc(
          signupUseCase: SignupUseCase(authRepo),
          sendOtpUseCase: SendOtpUseCase(authRepo),
        ),
      );
      sl.registerLazySingleton<ArtisansRepository>(() => artisansRepo);
      sl.registerFactory<ArtisanOrdersCubit>(
        () => ArtisanOrdersCubit(_FakeBookingDs()),
      );
      sl.registerFactory<MyArtisanProfileCubit>(
        () => MyArtisanProfileCubit(artisansRepo),
      );
      sl.registerFactory<ProfileCubit>(
        () => ProfileCubit(GetMeUseCase(profileRepo)),
      );
      sl.registerFactory<AddressCubit>(() => AddressCubit(_FakeAddressRepo()));
      sl.registerFactory<ReviewsCubit>(() => ReviewsCubit(_FakeReviewsRepo()));
      sl.registerFactory<StatsCubit>(() => StatsCubit(Dio()));

      final authCubit = AuthCubit(
        _FakeTokenStorage(hasTok: true, role: 'ARTISAN'),
        authRepo,
      );

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => ThemeCubit()),
            BlocProvider.value(value: authCubit),
          ],
          child: const MyApp(),
        ),
      );
      await _pumpFramesAssertNoError(tester);

      // Confirm artisan HomePage loaded once
      expect(find.text('Orders'), findsOneWidget);
      final earningsBeforeLogout = artisansRepo.earningsCalls;
      final withdrawalsBeforeLogout = artisansRepo.withdrawalsCalls;
      final getMeBeforeLogout = profileRepo.getMeCalls;

      // Trigger logout (same call ProfileLogoutButton makes)
      await authCubit.logoutRequested();
      await _pumpFramesAssertNoError(tester);

      // Must land cleanly on LoginPage with zero ErrorWidget frames and zero
      // redundant refetches to /artisans/earnings, /artisans/withdrawals, /auth/me
      expect(find.text('Sign In'), findsOneWidget);
      expect(artisansRepo.earningsCalls, earningsBeforeLogout);
      expect(artisansRepo.withdrawalsCalls, withdrawalsBeforeLogout);
      expect(profileRepo.getMeCalls, getMeBeforeLogout);

      await authCubit.close();
    },
  );

  testWidgets(
    'Customer guest -> login -> logout transitions cleanly with zero ErrorWidgets',
    (tester) async {
      AppConfig.setFlavor(AppFlavor.customer);
      SharedPreferences.setMockInitialValues({'has_seen_onboarding': true});

      await sl.reset();
      final artisansRepo = _SpyArtisansRepo();
      final profileRepo = _SpyProfileRepo(role: UserRole.customer);
      final authRepo = _FakeAuthRepo();

      sl.registerFactory<LoginBloc>(
        () => LoginBloc(loginUseCase: LoginUseCase(authRepo)),
      );
      sl.registerFactory<SignupBloc>(
        () => SignupBloc(
          signupUseCase: SignupUseCase(authRepo),
          sendOtpUseCase: SendOtpUseCase(authRepo),
        ),
      );
      sl.registerFactory<ServicesCubit>(
        () => ServicesCubit(_FakeServicesRepo()),
      );
      sl.registerFactory<FeaturedArtisansCubit>(
        () => FeaturedArtisansCubit(artisansRepo),
      );
      sl.registerFactory<MyBookingsCubit>(
        () => MyBookingsCubit(_FakeBookingDs()),
      );
      sl.registerFactory<ProfileCubit>(
        () => ProfileCubit(GetMeUseCase(profileRepo)),
      );
      sl.registerFactory<AddressCubit>(() => AddressCubit(_FakeAddressRepo()));
      sl.registerFactory<ReviewsCubit>(() => ReviewsCubit(_FakeReviewsRepo()));
      sl.registerFactory<StatsCubit>(() => StatsCubit(Dio()));

      final authCubit = AuthCubit(
        _FakeTokenStorage(hasTok: false, role: 'CUSTOMER'),
        authRepo,
      );

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => ThemeCubit()),
            BlocProvider.value(value: authCubit),
          ],
          child: const MyApp(),
        ),
      );
      await _pumpFramesAssertNoError(tester);

      // Guest -> Profile tab -> Sign In
      await tester.tap(find.text('Profile'));
      await _pumpFramesAssertNoError(tester);
      await tester.tap(find.text('Sign In').last);
      await _pumpFramesAssertNoError(tester);

      // Log in as customer
      authCubit.logIn(
        const UserEntity(
          id: 'u1',
          email: 'ada@example.com',
          name: 'Ada Obi',
          phone: '08012345678',
          role: UserRole.customer,
        ),
      );
      await _pumpFramesAssertNoError(tester);

      // Log out back to guest
      await authCubit.logoutRequested();
      await _pumpFramesAssertNoError(tester);

      await authCubit.close();
    },
  );
}
