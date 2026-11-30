import 'package:flutter/services.dart' as services;

/// Supported app build flavors.
enum AppFlavor { customer, artisan }

/// Global flavor configuration for the single-codebase FixConnect apps.
///
/// Can be set via `bootstrapApp(AppFlavor.customer / AppFlavor.artisan)` from
/// `main_customer.dart` / `main_artisan.dart`, via `--flavor customer|artisan`,
/// or via `--dart-define=APP_FLAVOR=artisan`.
class AppConfig {
  AppConfig._();

  static AppFlavor _flavor = _fromEnv();

  static AppFlavor _fromEnv() {
    // ignore: do_not_use_environment
    const raw = String.fromEnvironment('APP_FLAVOR');
    final value = raw.isNotEmpty ? raw : (services.appFlavor ?? 'customer');
    return value.toLowerCase() == 'artisan'
        ? AppFlavor.artisan
        : AppFlavor.customer;
  }

  static void setFlavor(AppFlavor flavor) {
    _flavor = flavor;
  }

  static AppFlavor get flavor => _flavor;
  static bool get isCustomer => _flavor == AppFlavor.customer;
  static bool get isArtisan => _flavor == AppFlavor.artisan;

  static String get appName => isArtisan ? 'FixConnect Pro' : 'FixConnect';
  static String get defaultRole => isArtisan ? 'ARTISAN' : 'CUSTOMER';
}
