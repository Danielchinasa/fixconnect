import 'package:fix_connect_mobile/app/app_config.dart';
import 'package:fix_connect_mobile/app/router/app_navigator.dart';
import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/core/network/token_storage.dart';
import 'package:fix_connect_mobile/core/utils/onboarding_prefs.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/data/dto/user_dto.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/data/services/google_auth_service.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/entities/user_entity.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// ── States ────────────────────────────────────────────────────────────────────

sealed class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthAuthenticated extends AuthState {
  const AuthAuthenticated([this.user]);

  /// Null during mock/stub flows; populated once the real API is integrated.
  final UserEntity? user;
}

class AuthGuest extends AuthState {
  const AuthGuest();
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

// ── Cubit ─────────────────────────────────────────────────────────────────────

/// Holds the global session state.
///
/// The root [BlocListener] in [MyApp] reacts to state changes and navigates
/// to the appropriate screen automatically.
///
/// Feature BLoCs (LoginBloc, OtpBloc …) emit their own success states.
/// When a page receives a success, it calls [logIn] here to set the session.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(
    this._tokenStorage, [
    this._authRepository,
    this._googleAuthService,
  ]) : super(const AuthInitial());

  final TokenStorage _tokenStorage;
  final AuthRepository? _authRepository;
  final GoogleAuthService? _googleAuthService;

  /// Called once on app start to restore an existing session.
  /// Emits [AuthAuthenticated] if a stored token is found, [AuthGuest] if
  /// onboarding was already seen, or [AuthUnauthenticated] on first launch.
  Future<void> init() async {
    final hasToken = await _tokenStorage.hasToken();
    if (!hasToken) {
      final seen = await OnboardingPrefs.hasSeenOnboarding();
      emit(
        (seen && AppConfig.isCustomer)
            ? const AuthGuest()
            : const AuthUnauthenticated(),
      );
      return;
    }
    final userJson = await _tokenStorage.getUser();
    final user = userJson != null ? UserDto.fromJson(userJson) : null;
    if (user != null &&
        ((AppConfig.isArtisan && user.role != UserRole.artisan) ||
            (AppConfig.isCustomer && user.role == UserRole.artisan))) {
      await _tokenStorage.clear();
      emit(
        AppConfig.isCustomer
            ? const AuthGuest()
            : const AuthUnauthenticated(),
      );
      return;
    }
    emit(AuthAuthenticated(user));
  }

  /// Enters guest browsing mode and marks onboarding as seen.
  Future<void> continueAsGuest() async {
    await OnboardingPrefs.markOnboardingSeen();
    if (state is AuthGuest) {
      AppNavigator.clearPendingRoute();
      AppNavigator.navigatorKey.currentState?.pushNamedAndRemoveUntil(
        AppRoutes.home,
        (_) => false,
      );
      return;
    }
    emit(const AuthGuest());
  }

  /// Call when login or OTP verification succeeds.
  void logIn([UserEntity? user]) {
    emit(AuthAuthenticated(user));
    // Persist user data in the background for session restoration.
    if (user is UserDto) {
      _tokenStorage.saveUser(user.toJson());
    }
  }

  /// Call when the user logs out.
  /// Customer flavor returns to guest browsing; Artisan flavor returns to login.
  void logOut() {
    emit(AppConfig.isCustomer ? const AuthGuest() : const AuthUnauthenticated());
    _tokenStorage.clear();
  }

  /// Calls backend logout first, signs out of Google best-effort, then clears local session.
  Future<void> logoutRequested() async {
    try {
      await _authRepository?.logout();
    } catch (_) {
      // Ignore remote errors and force local logout to unblock the user.
    }
    await _googleAuthService?.signOut();
    logOut();
  }
}
