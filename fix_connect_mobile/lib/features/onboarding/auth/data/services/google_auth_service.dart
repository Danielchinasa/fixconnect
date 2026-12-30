import 'dart:io' show Platform;

import 'package:fix_connect_mobile/core/constants/google_auth_config.dart';
import 'package:fix_connect_mobile/core/errors/exceptions.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Raw Google account credentials returned by the native Google Sign-In sheet.
class GoogleAuthCredentials {
  const GoogleAuthCredentials({
    required this.idToken,
    required this.email,
    this.displayName,
    this.photoUrl,
  });

  final String idToken;
  final String email;
  final String? displayName;
  final String? photoUrl;
}

/// Wrapper around the native Google Sign-In SDK so auth flows stay testable.
abstract interface class GoogleAuthService {
  /// Opens the native Google account chooser and returns an ID token for
  /// backend verification. Returns `null` if the user cancels the sheet.
  Future<GoogleAuthCredentials?> signIn();

  /// Signs out of the local Google Sign-In session (best-effort).
  Future<void> signOut();
}

class GoogleAuthServiceImpl implements GoogleAuthService {
  GoogleAuthServiceImpl({GoogleSignIn? googleSignIn})
    : _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final GoogleSignIn _googleSignIn;
  Future<void>? _initFuture;

  Future<void> _ensureInitialized() {
    final existing = _initFuture;
    if (existing != null) return existing;

    final future = _googleSignIn.initialize(
      clientId: Platform.isIOS ? GoogleAuthConfig.effectiveIosClientId : null,
      serverClientId: GoogleAuthConfig.effectiveServerClientId,
    );
    _initFuture = future.catchError((Object error) {
      // Reset so a subsequent attempt can retry initialization.
      _initFuture = null;
      throw error;
    });
    return _initFuture!;
  }

  @override
  Future<GoogleAuthCredentials?> signIn() async {
    try {
      await _ensureInitialized();
      final account = await _googleSignIn.authenticate(
        scopeHint: const ['email', 'profile'],
      );
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const ServerException(
          message:
              'Could not verify your Google account. Please ensure Google Sign-In is configured and try again.',
        );
      }
      return GoogleAuthCredentials(
        idToken: idToken,
        email: account.email,
        displayName: account.displayName,
        photoUrl: account.photoUrl,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      if (e.code == GoogleSignInExceptionCode.clientConfigurationError ||
          e.code == GoogleSignInExceptionCode.providerConfigurationError) {
        throw const ServerException(
          message:
              'Google Sign-In is not fully configured on this build yet. Please use email and password or finish Firebase Google Sign-In setup.',
        );
      }
      throw ServerException(
        message: e.description?.isNotEmpty == true
            ? e.description!
            : 'Google Sign-In failed. Please try again.',
      );
    } on UnsupportedError {
      throw const ServerException(
        message: 'Google Sign-In is not supported on this device.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      if (_initFuture != null) {
        await _initFuture;
        await _googleSignIn.signOut();
      }
    } catch (_) {
      // Best-effort — local logout must never be blocked by Google SDK errors.
    }
  }
}
