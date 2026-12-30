/// Configuration for Google Sign-In across Customer and Artisan flavors.
///
/// By default, `google_sign_in` reads client IDs from each platform's Firebase
/// config file (`GoogleService-Info.plist` on iOS, `google-services.json` on
/// Android). You can also supply or override the Web OAuth Client ID (used by
/// the backend to verify `idToken`s) and iOS Client ID via `--dart-define`:
///
/// ```sh
/// flutter run --flavor customer -t lib/main_customer.dart \
///   --dart-define=GOOGLE_SERVER_CLIENT_ID=<your-web-client-id>.apps.googleusercontent.com
/// ```
class GoogleAuthConfig {
  GoogleAuthConfig._();

  /// Web OAuth 2.0 Client ID (type 3 in Firebase / Google Cloud Console).
  /// Defaults to the `fixconnect-451e5` Firebase Web Client ID so both Android
  /// and iOS mint ID tokens with the same `aud` claim without extra build flags.
  /// Can still be overridden via `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.
  // ignore: do_not_use_environment
  static const String serverClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '789405951611-qa28htmtohb7qbd5ie6gp7qd9kdedlum.apps.googleusercontent.com',
  );

  /// Optional iOS OAuth 2.0 Client ID override. Leave empty to read `CLIENT_ID`
  /// automatically from the flavor's `GoogleService-Info.plist`.
  // ignore: do_not_use_environment
  static const String iosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue: '',
  );

  static String? get effectiveServerClientId =>
      serverClientId.trim().isEmpty ? null : serverClientId.trim();

  static String? get effectiveIosClientId =>
      iosClientId.trim().isEmpty ? null : iosClientId.trim();
}
