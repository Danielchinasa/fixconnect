class AppRoutes {
  // ── Splash gate ──────────────────────────────────────────────────────────────
  static const splash = '/';

  // ── Onboarding ──────────────────────────────────────────────────────────────
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const signup = '/signup';
  static const otp = '/otp';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';

  // ── Main app ─────────────────────────────────────────────────────────────────
  static const home = '/home';
  static const artisanProfile = '/artisan-profile';
  static const servicesAll = '/services';
  static const serviceDetail = '/service-detail';

  // ── Profile sub-pages ────────────────────────────────────────────────────────
  static const settings = '/settings';
  static const editProfile = '/edit-profile';
  static const personalInformation = '/personal-information';
  static const paymentMethods = '/payment-methods';
  static const savedAddresses = '/saved-addresses';

  // ── Feature pages ─────────────────────────────────────────────────────────────
  static const bookingFlow = '/booking-flow';
  static const bookingDetail = '/booking-detail';
  static const escrowPayment = '/escrow-payment';
  static const jobCompletion = '/job-completion';
  static const writeReview = '/write-review';
  static const notifications = '/notifications';
  static const searchResults = '/search-results';
  static const helpSupport = '/help-support';
  static const termsPrivacy = '/terms-privacy';

  // ── Artisan onboarding ───────────────────────────────────────────────────────
  static const artisanSetup = '/artisan-setup';
  static const artisanVerification = '/artisan-verification';

  // ── Listings ─────────────────────────────────────────────────────────────────
  static const artisansAll = '/artisans-all';
  static const categoryArtisans = '/category-artisans';
  static const myArtisanProfile = '/my-artisan-profile';
}
