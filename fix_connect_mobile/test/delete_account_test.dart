import 'package:fix_connect_mobile/app/theme/theme_cubit.dart';
import 'package:fix_connect_mobile/core/errors/failures.dart';
import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/core/network/token_storage.dart';
import 'package:fix_connect_mobile/core/utils/screen_util.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/cubit/auth_cubit.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/data/dto/user_dto.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/data/services/google_auth_service.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/entities/user_entity.dart';
import 'package:fix_connect_mobile/features/profile/domain/repositories/profile_repository.dart';
import 'package:fix_connect_mobile/features/profile/presentation/pages/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeTokenStorage implements TokenStorage {
  bool cleared = false;

  @override
  Future<void> clear() async {
    cleared = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGoogleAuthService implements GoogleAuthService {
  _FakeGoogleAuthService({this.credentials});

  GoogleAuthCredentials? credentials;
  int signInCalls = 0;
  int signOutCalls = 0;

  @override
  Future<GoogleAuthCredentials?> signIn() async {
    signInCalls++;
    return credentials;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
}

class _FakeProfileRepository implements ProfileRepository {
  _FakeProfileRepository({this.deleteResult = const Ok(null)});

  Result<void> deleteResult;
  String? capturedPassword;
  String? capturedGoogleIdToken;
  String? capturedReason;
  int deleteCalls = 0;

  @override
  Future<Result<void>> deleteAccount({
    String? password,
    String? googleIdToken,
    String? reason,
  }) async {
    deleteCalls++;
    capturedPassword = password;
    capturedGoogleIdToken = googleIdToken;
    capturedReason = reason;
    return deleteResult;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const sampleUser = UserEntity(
    id: 'u-1',
    name: 'Amaka Obi',
    email: 'amaka@example.com',
    phone: '+2348012345678',
    role: UserRole.customer,
    hasPassword: true,
  );

  const googleOnlyUser = UserEntity(
    id: 'u-2',
    name: 'Tunde Ade',
    email: 'tunde@gmail.com',
    phone: '',
    role: UserRole.customer,
    hasPassword: false,
  );

  group('UserDto.hasPassword parsing', () {
    test('parses hasPassword: false and defaults to true when omitted', () {
      final googleUser = UserDto.fromJson({
        'id': 'u-g',
        'firstName': 'Tunde',
        'lastName': 'Ade',
        'email': 'tunde@gmail.com',
        'role': 'CUSTOMER',
        'hasPassword': false,
      });
      expect(googleUser.hasPassword, isFalse);
      expect(googleUser.toJson()['hasPassword'], isFalse);

      final legacyUser = UserDto.fromJson({
        'id': 'u-l',
        'firstName': 'Amaka',
        'lastName': 'Obi',
        'email': 'amaka@example.com',
        'role': 'CUSTOMER',
      });
      expect(legacyUser.hasPassword, isTrue);
    });
  });

  group('SettingsPage Delete Account flow', () {
    testWidgets(
      'deletes account with password & reason, clears session, and logs user out',
      (tester) async {
        final tokenStorage = _FakeTokenStorage();
        final authCubit = AuthCubit(tokenStorage)..logIn(sampleUser);
        final themeCubit = ThemeCubit();
        final repo = _FakeProfileRepository();

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<AuthCubit>.value(value: authCubit),
              BlocProvider<ThemeCubit>.value(value: themeCubit),
            ],
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  ScreenUtil.init(context);
                  return SettingsPage(profileRepository: repo);
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Change Password'), findsOneWidget);

        await tester.ensureVisible(find.text('Delete Account'));
        await tester.pumpAndSettle();
        expect(find.text('Delete Account'), findsOneWidget);

        await tester.tap(find.text('Delete Account'));
        await tester.pumpAndSettle();

        // Confirm button disabled before password is entered
        final deleteBtn = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Delete My Account'),
        );
        expect(deleteBtn.onPressed, isNull);

        // Select optional reason & enter password
        await tester.tap(find.text('Privacy concerns'));
        await tester.enterText(find.byType(TextField), 'MySecret123');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Delete My Account'));
        await tester.pumpAndSettle();

        expect(repo.capturedPassword, 'MySecret123');
        expect(repo.capturedGoogleIdToken, isNull);
        expect(repo.capturedReason, 'Privacy concerns');
        expect(tokenStorage.cleared, isTrue);
        expect(authCubit.state, isNot(isA<AuthAuthenticated>()));
        expect(
          find.text('Your account has been permanently deleted.'),
          findsOneWidget,
        );

        await authCubit.close();
        await themeCubit.close();
      },
    );

    testWidgets(
      'Google-only user sees Set a Password and deletes via Google re-verification without password field',
      (tester) async {
        final tokenStorage = _FakeTokenStorage();
        final authCubit = AuthCubit(tokenStorage)..logIn(googleOnlyUser);
        final themeCubit = ThemeCubit();
        final repo = _FakeProfileRepository();
        final googleService = _FakeGoogleAuthService(
          credentials: const GoogleAuthCredentials(
            idToken: 'fresh-google-id-token',
            email: 'tunde@gmail.com',
          ),
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<AuthCubit>.value(value: authCubit),
              BlocProvider<ThemeCubit>.value(value: themeCubit),
            ],
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  ScreenUtil.init(context);
                  return SettingsPage(
                    profileRepository: repo,
                    googleAuthService: googleService,
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Set a Password'), findsOneWidget);
        expect(find.text('Change Password'), findsNothing);

        await tester.ensureVisible(find.text('Delete Account'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete Account'));
        await tester.pumpAndSettle();

        // No password TextField shown for Google-only accounts
        expect(find.byType(TextField), findsNothing);
        expect(find.text('Verify with Google & Delete'), findsOneWidget);

        await tester.tap(find.text('Switching account'));
        await tester.tap(find.text('Verify with Google & Delete'));
        await tester.pumpAndSettle();

        expect(googleService.signInCalls, 1);
        expect(googleService.signOutCalls, 1);
        expect(repo.capturedPassword, isNull);
        expect(repo.capturedGoogleIdToken, 'fresh-google-id-token');
        expect(repo.capturedReason, 'Switching account');
        expect(tokenStorage.cleared, isTrue);
        expect(authCubit.state, isNot(isA<AuthAuthenticated>()));

        await authCubit.close();
        await themeCubit.close();
      },
    );

    testWidgets(
      'Google-only delete keeps account intact when user cancels Google sheet',
      (tester) async {
        final tokenStorage = _FakeTokenStorage();
        final authCubit = AuthCubit(tokenStorage)..logIn(googleOnlyUser);
        final themeCubit = ThemeCubit();
        final repo = _FakeProfileRepository();
        final googleService = _FakeGoogleAuthService(credentials: null);

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<AuthCubit>.value(value: authCubit),
              BlocProvider<ThemeCubit>.value(value: themeCubit),
            ],
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  ScreenUtil.init(context);
                  return SettingsPage(
                    profileRepository: repo,
                    googleAuthService: googleService,
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Delete Account'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete Account'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Verify with Google & Delete'));
        await tester.pumpAndSettle();

        expect(googleService.signInCalls, 1);
        expect(repo.deleteCalls, 0);
        expect(tokenStorage.cleared, isFalse);
        expect(authCubit.state, isA<AuthAuthenticated>());

        await authCubit.close();
        await themeCubit.close();
      },
    );

    testWidgets(
      'shows backend error inline and keeps session active if deletion fails',
      (tester) async {
        final tokenStorage = _FakeTokenStorage();
        final authCubit = AuthCubit(tokenStorage)..logIn(sampleUser);
        final themeCubit = ThemeCubit();
        final repo = _FakeProfileRepository(
          deleteResult: const Err(
            ServerFailure(
              'You have an active booking in escrow. Resolve it before deleting your account.',
              statusCode: 400,
            ),
          ),
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<AuthCubit>.value(value: authCubit),
              BlocProvider<ThemeCubit>.value(value: themeCubit),
            ],
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  ScreenUtil.init(context);
                  return SettingsPage(profileRepository: repo);
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Delete Account'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete Account'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'MySecret123');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete My Account'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('active booking in escrow'),
          findsOneWidget,
        );
        expect(authCubit.state, isA<AuthAuthenticated>());
        expect(tokenStorage.cleared, isFalse);

        await authCubit.close();
        await themeCubit.close();
      },
    );

    testWidgets('hides Delete Account when user is not authenticated', (
      tester,
    ) async {
      final authCubit = AuthCubit(_FakeTokenStorage());
      final themeCubit = ThemeCubit();

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AuthCubit>.value(value: authCubit),
            BlocProvider<ThemeCubit>.value(value: themeCubit),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return SettingsPage(profileRepository: _FakeProfileRepository());
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Delete Account'), findsNothing);

      await authCubit.close();
      await themeCubit.close();
    });
  });
}
