import 'package:fix_connect_mobile/app/app_config.dart';
import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/core/errors/exceptions.dart';
import 'package:fix_connect_mobile/core/errors/failures.dart';
import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/core/network/token_storage.dart';
import 'package:fix_connect_mobile/core/widgets/google_sign_in_button.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/cubit/auth_cubit.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/data/services/google_auth_service.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/entities/google_auth_result.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/entities/user_entity.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/repositories/auth_repository.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/usecases/google_sign_in_usecase.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/usecases/login_usecase.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/usecases/send_otp_usecase.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/usecases/signup_usecase.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/presentation/blocs/login_bloc.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/presentation/blocs/signup_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGoogleAuthService implements GoogleAuthService {
  _FakeGoogleAuthService({this.credentials, this.errorToThrow});

  final GoogleAuthCredentials? credentials;
  final Object? errorToThrow;
  int signInCalls = 0;
  int signOutCalls = 0;

  @override
  Future<GoogleAuthCredentials?> signIn() async {
    signInCalls++;
    if (errorToThrow != null) throw errorToThrow!;
    return credentials;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.googleResult});

  final Result<GoogleAuthResult>? googleResult;
  String? lastIdToken;
  String? lastRole;
  int googleAuthCalls = 0;

  @override
  Future<Result<GoogleAuthResult>> signInWithGoogle({
    required String idToken,
    required String role,
  }) async {
    googleAuthCalls++;
    lastIdToken = idToken;
    lastRole = role;
    return googleResult ??
        const Err(ServerFailure('Unexpected Google auth call'));
  }

  @override
  Future<void> logout() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTokenStorage extends TokenStorage {
  _FakeTokenStorage() : super(const FlutterSecureStorage());
  int clearCalls = 0;

  @override
  Future<bool> hasToken() async => false;

  @override
  Future<Map<String, dynamic>?> getUser() async => null;

  @override
  Future<void> clear() async {
    clearCalls++;
  }
}

const _customerUser = UserEntity(
  id: 'u-cust',
  email: 'ada@gmail.com',
  name: 'Ada Obi',
  phone: '',
  role: UserRole.customer,
);

const _artisanUser = UserEntity(
  id: 'u-art',
  email: 'musa@gmail.com',
  name: 'Musa Bello',
  phone: '',
  role: UserRole.artisan,
);

const _sampleCreds = GoogleAuthCredentials(
  idToken: 'eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.sample',
  email: 'ada@gmail.com',
  displayName: 'Ada Obi',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() async {
    AppConfig.setFlavor(AppFlavor.customer);
    await sl.reset();
  });

  group('GoogleSignInUseCase', () {
    test('returns Ok(null) without calling backend when user cancels', () async {
      final google = _FakeGoogleAuthService(credentials: null);
      final repo = _FakeAuthRepository();
      final useCase = GoogleSignInUseCase(google, repo);

      final result = await useCase(const GoogleSignInParams(role: 'CUSTOMER'));

      expect(result, const Ok<GoogleAuthResult?>(null));
      expect(google.signInCalls, 1);
      expect(repo.googleAuthCalls, 0);
    });

    test('exchanges Google ID token with backend and returns user + isNewUser', () async {
      final google = _FakeGoogleAuthService(credentials: _sampleCreds);
      final repo = _FakeAuthRepository(
        googleResult: const Ok(
          GoogleAuthResult(user: _artisanUser, isNewUser: true),
        ),
      );
      final useCase = GoogleSignInUseCase(google, repo);

      final result = await useCase(const GoogleSignInParams(role: 'ARTISAN'));

      expect(result, isA<Ok<GoogleAuthResult?>>());
      final value = (result as Ok<GoogleAuthResult?>).value!;
      expect(value.user, _artisanUser);
      expect(value.isNewUser, isTrue);
      expect(repo.lastIdToken, _sampleCreds.idToken);
      expect(repo.lastRole, 'ARTISAN');
    });

    test('maps SDK ServerException into Err(ServerFailure)', () async {
      final google = _FakeGoogleAuthService(
        errorToThrow: const ServerException(
          message: 'Google Sign-In not configured',
        ),
      );
      final repo = _FakeAuthRepository();
      final useCase = GoogleSignInUseCase(google, repo);

      final result = await useCase(const GoogleSignInParams(role: 'CUSTOMER'));

      expect(result, isA<Err<GoogleAuthResult?>>());
      expect(
        (result as Err<GoogleAuthResult?>).failure.message,
        'Google Sign-In not configured',
      );
      expect(repo.googleAuthCalls, 0);
    });
  });

  group('LoginBloc & SignupBloc Google Sign-In', () {
    test('LoginBloc emits loading -> success and silently resets on cancel', () async {
      final cancelGoogle = _FakeGoogleAuthService(credentials: null);
      final repo = _FakeAuthRepository();
      final cancelBloc = LoginBloc(
        loginUseCase: LoginUseCase(repo),
        googleSignInUseCase: GoogleSignInUseCase(cancelGoogle, repo),
      );

      final cancelStates = <LoginState>[];
      final sub1 = cancelBloc.stream.listen(cancelStates.add);
      cancelBloc.add(const LoginWithGoogleRequested(role: 'CUSTOMER'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(cancelStates, const [LoginGoogleLoading(), LoginInitial()]);
      await sub1.cancel();
      await cancelBloc.close();

      final okGoogle = _FakeGoogleAuthService(credentials: _sampleCreds);
      final okRepo = _FakeAuthRepository(
        googleResult: const Ok(
          GoogleAuthResult(user: _customerUser, isNewUser: false),
        ),
      );
      final okBloc = LoginBloc(
        loginUseCase: LoginUseCase(okRepo),
        googleSignInUseCase: GoogleSignInUseCase(okGoogle, okRepo),
      );
      final okStates = <LoginState>[];
      final sub2 = okBloc.stream.listen(okStates.add);
      okBloc.add(const LoginWithGoogleRequested(role: 'CUSTOMER'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(okStates, const [
        LoginGoogleLoading(),
        LoginSuccess(_customerUser, isNewUser: false),
      ]);
      await sub2.cancel();
      await okBloc.close();
    });

    test('SignupBloc emits SignupGoogleSuccess on Google Sign-In', () async {
      final google = _FakeGoogleAuthService(credentials: _sampleCreds);
      final repo = _FakeAuthRepository(
        googleResult: const Ok(
          GoogleAuthResult(user: _artisanUser, isNewUser: true),
        ),
      );
      final bloc = SignupBloc(
        signupUseCase: SignupUseCase(repo),
        sendOtpUseCase: SendOtpUseCase(repo),
        googleSignInUseCase: GoogleSignInUseCase(google, repo),
      );

      final states = <SignupState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const SignupWithGoogleRequested(role: 'ARTISAN'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(states, const [
        SignupGoogleLoading(),
        SignupGoogleSuccess(_artisanUser, isNewUser: true),
      ]);
      await sub.cancel();
      await bloc.close();
    });

    test('AuthCubit.logoutRequested signs out of GoogleAuthService', () async {
      final google = _FakeGoogleAuthService();
      final repo = _FakeAuthRepository();
      final storage = _FakeTokenStorage();
      final cubit = AuthCubit(storage, repo, google);

      await cubit.logoutRequested();

      expect(google.signOutCalls, 1);
      expect(storage.clearCalls, 1);
      await cubit.close();
    });
  });

  group('GoogleSignInButton widget', () {
    testWidgets('triggers onTap when enabled and shows spinner when loading', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GoogleSignInButton(
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Continue with Google'), findsOneWidget);
      await tester.tap(find.text('Continue with Google'));
      expect(tapped, isTrue);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GoogleSignInButton(
              onTap: null,
              isLoading: true,
            ),
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });
}
