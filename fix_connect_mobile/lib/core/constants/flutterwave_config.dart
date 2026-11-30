/// Flutterwave gateway configuration.
///
/// In production, pass the public key via --dart-define:
///   flutter run --dart-define=FLW_PUBLIC_KEY=FLWPUBK_TEST-xxxxx
// ignore: avoid_classes_with_only_static_members
class FlutterwaveConfig {
  /// Public key from the Flutterwave dashboard.
  // ignore: do_not_use_environment
  static const publicKey = String.fromEnvironment(
    'FLW_PUBLIC_KEY',
    defaultValue: 'FLWPUBK_TEST-cf6ff7200481390ecd35b83daa8dd0bf-X',
  );

  /// Redirect URL shown after payment on Flutterwave's end.
  static const redirectUrl = 'https://fixconnect.app/payment/callback';

  /// Whether to use Flutterwave test mode.
  // ignore: do_not_use_environment
  static const isTestMode = bool.fromEnvironment(
    'FLW_TEST_MODE',
    defaultValue: true,
  );
}
