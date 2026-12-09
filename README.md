# FixConnect

**Connecting skilled artisans with customers, seamlessly.**

FixConnect is a proprietary two-sided local services marketplace mobile platform (Android & iOS) built with a single Flutter codebase supporting two dedicated app flavors:

- **FixConnect (`customer`)** — Browse services and verified artisans, request quotes, pay securely into escrow, confirm completed work, and leave reviews.
- **FixConnect Pro (`artisan`)** — Manage incoming booking requests, send quotes, upload proof-of-work completion photos, track earnings, and complete KYC verification.

---

## Key Features

- **Dual App Flavors (`customer` & `artisan`):** Separate entrypoints, app names, bundle IDs, and role-enforced authentication.
- **Guest Browsing & Seamless Auth:** Customers can browse services and artisan profiles as guests and resume their intended action immediately after signing in.
- **Email & OTP Verification:** 4-digit email OTP verification on signup and unverified login attempts, with JWT access/refresh token rotation.
- **Artisan KYC & Verification:** Artisans submit government ID and selfie verification (`POST /api/v1/artisans/kyc`); only verified artisans are surfaced to customers.
- **Location-Prioritized Discovery:** Dynamically prioritizes artisans in the customer's active city/saved address across Home, Category, Search, and View All views.
- **Quote-to-Escrow Booking Flow:** Request a quote -> accept & pay into escrow -> job in progress -> artisan uploads proof-of-work photos -> customer confirms (with 24h auto-release countdown) or raises a dispute.
- **Push Notifications (Foreground & Background):** Firebase Cloud Messaging (FCM) with high-importance Android notification sound channel and direct navigation to the relevant booking.

---

## Tech Stack

- **Mobile (`fix_connect_mobile/`):** Flutter, Dart (`^3.9.2`), `flutter_bloc`, `get_it`, `dio`, `flutter_secure_storage`, `firebase_core`, `firebase_messaging`, `flutterwave_standard`
- **Backend (`fix_connect_backend`):** NestJS (TypeScript), Prisma ORM, PostgreSQL, Firebase Admin SDK, Paystack / Flutterwave

---

## Repository Structure

```text
fixconnect/
├── docs/                  # Implementation notes & plans
└── fix_connect_mobile/    # Flutter app (customer & artisan flavors)
    ├── lib/
    │   ├── main_customer.dart
    │   ├── main_artisan.dart
    │   ├── app/           # App shell, routing, theming, config
    │   ├── core/          # Network, DI, notifications, constants, widgets
    │   └── features/      # Auth, onboarding, home, bookings, earnings, profile, support
    ├── android/
    └── ios/
```

---

## Local Setup & Running

### Prerequisites

- Flutter SDK (`^3.9.2`), Xcode (iOS), Android Studio / Android SDK (Android)
- Running instance of `fix_connect_backend` (default port `3000`)

### 1. Secrets & Firebase Config (Not Committed)

Secret keys and Firebase config files are excluded from version control:

- Place your local Firebase config files before building:
  - `fix_connect_mobile/android/app/src/customer/google-services.json`
  - `fix_connect_mobile/android/app/src/artisan/google-services.json`
  - `fix_connect_mobile/ios/Runner/GoogleService-Info.plist`
- Pass runtime keys with `--dart-define`:
  - `BASE_URL` — Backend API base URL (defaults to `http://10.0.2.2:3000/api/v1` on Android and `http://localhost:3000/api/v1` on iOS)
  - `FLW_PUBLIC_KEY` — Flutterwave public key
  - `FIREBASE_IOS_API_KEY` — Optional iOS Firebase API key override per flavor

### 2. Install Dependencies

```bash
cd fix_connect_mobile
flutter pub get
```

### 3. Run on Emulator / Simulator

```bash
# Customer app
flutter run --flavor customer -t lib/main_customer.dart \
  --dart-define=FLW_PUBLIC_KEY=your_flutterwave_public_key

# Artisan app
flutter run --flavor artisan -t lib/main_artisan.dart
```

### 4. Run on a Physical Android Device (USB Debugging)

Forward port `3000` over USB so `localhost` on the phone reaches your local backend:

```bash
~/Library/Android/sdk/platform-tools/adb reverse tcp:3000 tcp:3000

# Customer app
flutter run -d <DEVICE_ID> --flavor customer -t lib/main_customer.dart \
  --dart-define=BASE_URL=http://localhost:3000/api/v1 \
  --dart-define=FLW_PUBLIC_KEY=your_flutterwave_public_key

# Artisan app
flutter run -d <DEVICE_ID> --flavor artisan -t lib/main_artisan.dart \
  --dart-define=BASE_URL=http://localhost:3000/api/v1
```

---

## License

**Proprietary & Confidential — All Rights Reserved.**  
This software is private and not open source. Unauthorized copying, distribution, modification, or use of this codebase, in whole or in part, is strictly prohibited.
