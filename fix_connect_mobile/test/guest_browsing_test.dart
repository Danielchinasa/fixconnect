import 'package:fix_connect_mobile/app/app_config.dart';
import 'package:fix_connect_mobile/core/network/token_storage.dart';
import 'package:fix_connect_mobile/core/utils/screen_util.dart';
import 'package:fix_connect_mobile/core/widgets/guest_auth_prompt.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/artisan/artisan_booking_bar.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/cubit/auth_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTokenStorage extends TokenStorage {
  _FakeTokenStorage({this.tokenPresent = false})
      : super(const FlutterSecureStorage());

  final bool tokenPresent;

  @override
  Future<bool> hasToken() async => tokenPresent;

  @override
  Future<Map<String, dynamic>?> getUser() async => null;

  @override
  Future<void> clear() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthCubit guest browsing', () {
    test('emits AuthUnauthenticated on first launch when onboarding not seen',
        () async {
      SharedPreferences.setMockInitialValues({});
      final cubit = AuthCubit(_FakeTokenStorage(tokenPresent: false));

      await cubit.init();
      expect(cubit.state, isA<AuthUnauthenticated>());
      await cubit.close();
    });

    test('emits AuthGuest when onboarding was already seen and no token',
        () async {
      AppConfig.setFlavor(AppFlavor.customer);
      SharedPreferences.setMockInitialValues({'has_seen_onboarding': true});
      final cubit = AuthCubit(_FakeTokenStorage(tokenPresent: false));

      await cubit.init();
      expect(cubit.state, isA<AuthGuest>());
      await cubit.close();
    });

    test('artisan flavor requires login even after onboarding seen', () async {
      AppConfig.setFlavor(AppFlavor.artisan);
      SharedPreferences.setMockInitialValues({'has_seen_onboarding': true});
      final cubit = AuthCubit(_FakeTokenStorage(tokenPresent: false));

      await cubit.init();
      expect(cubit.state, isA<AuthUnauthenticated>());
      AppConfig.setFlavor(AppFlavor.customer);
      await cubit.close();
    });

    test('continueAsGuest marks onboarding seen and emits AuthGuest', () async {
      SharedPreferences.setMockInitialValues({});
      final cubit = AuthCubit(_FakeTokenStorage(tokenPresent: false));

      await cubit.continueAsGuest();
      expect(cubit.state, isA<AuthGuest>());

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('has_seen_onboarding'), isTrue);
      await cubit.close();
    });

    test('logOut emits AuthGuest in customer flavor and AuthUnauthenticated in artisan flavor',
        () async {
      AppConfig.setFlavor(AppFlavor.customer);
      final customerCubit = AuthCubit(_FakeTokenStorage(tokenPresent: true));
      customerCubit.logOut();
      expect(customerCubit.state, isA<AuthGuest>());
      await customerCubit.close();

      AppConfig.setFlavor(AppFlavor.artisan);
      final artisanCubit = AuthCubit(_FakeTokenStorage(tokenPresent: true));
      artisanCubit.logOut();
      expect(artisanCubit.state, isA<AuthUnauthenticated>());
      AppConfig.setFlavor(AppFlavor.customer);
      await artisanCubit.close();
    });
  });

  group('Guest UI gates', () {
    testWidgets('GuestPromptView renders Sign In and Create Free Account',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              ScreenUtil.init(context);
              return const Scaffold(
                body: GuestPromptView(
                  icon: Icons.calendar_today_rounded,
                  title: 'See Your Bookings',
                  message: 'Sign in to continue.',
                ),
              );
            },
          ),
        ),
      );

      expect(find.text('See Your Bookings'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Create Free Account'), findsOneWidget);
    });

    testWidgets('ArtisanBookingBar prompts guest to sign in on Book Now tap',
        (tester) async {
      SharedPreferences.setMockInitialValues({'has_seen_onboarding': true});
      final authCubit = AuthCubit(_FakeTokenStorage(tokenPresent: false));
      await authCubit.init();

      const artisan = ArtisanModel(
        id: 'a1',
        name: 'Musa Bello',
        specialty: 'Plumber',
        rating: 4.8,
        reviews: 12,
        location: 'Lagos',
        startingPrice: '₦5,000',
        isVerified: true,
        isOnline: true,
        bio: 'Experienced plumber',
        completedJobs: 20,
      );

      await tester.pumpWidget(
        BlocProvider<AuthCubit>.value(
          value: authCubit,
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const Scaffold(
                  bottomNavigationBar: ArtisanBookingBar(artisan: artisan),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Book Now'));
      await tester.pumpAndSettle();

      expect(find.text('Sign in to book Musa Bello'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Create Free Account'), findsOneWidget);

      await authCubit.close();
    });
  });
}
