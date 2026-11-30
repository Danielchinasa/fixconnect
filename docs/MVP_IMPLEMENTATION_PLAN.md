# FixConnect MVP Implementation Plan

> **Core Principle:** FixConnect must serve *everyone*—including non-tech-savvy and low-literacy users. Every flow should use plain language, minimal typing, large tap targets, and zero dead buttons.

We will implement these improvements **one phase at a time**, verifying each phase before moving to the next.

---

## Phase 1: Guest Browsing (Browse First, Sign Up Only to Book)

**Goal:** Let any user open the app, browse services, search artisans, and view artisan profiles *without* creating an account first. Prompt for sign-in only when they try to **Book**, view **My Bookings**, or open **Profile**.

### Step 1.1 — Add `AuthGuest` state to `AuthCubit`
- **File:** `fix_connect_mobile/lib/features/onboarding/auth/cubit/auth_cubit.dart`
- **Changes:**
  - Add `class AuthGuest extends AuthState { const AuthGuest(); }`.
  - Add a helper getter on `AuthState` or `AuthCubit`: `bool get isGuest => state is AuthGuest;` (and `bool get isAuthenticated => state is AuthAuthenticated;`).
  - Add `void continueAsGuest()` which emits `const AuthGuest()`.
  - Update `init()`: if `!hasToken` and the user has already seen onboarding (or when entering guest mode), emit `AuthGuest()` instead of forcing `AuthUnauthenticated()` to login. Keep `AuthUnauthenticated` for explicit logout or first-time onboarding.

### Step 1.2 — Update Root Navigation & Onboarding Exit
- **Files:**
  - `fix_connect_mobile/lib/app/app.dart`
  - `fix_connect_mobile/lib/features/onboarding/carousel/presentation/carousel_page.dart`
- **Changes:**
  - In `MyApp` (`app.dart`), update `BlocListener<AuthCubit, AuthState>`:
    - `AuthAuthenticated` or `AuthGuest` → navigate to `AppRoutes.home` (remove previous routes).
    - `AuthUnauthenticated` → if onboarding not seen, go to `AppRoutes.onboarding`; if seen, go to `AppRoutes.home` as guest (or `login` only if user explicitly tapped "Sign Out" / "Sign In").
  - On `CarouselPage`, add/update the secondary action **"Browse Services First"** (calls `context.read<AuthCubit>().continueAsGuest()` and marks onboarding seen) alongside **"Sign In / Create Account"**.

### Step 1.3 — Guard Authenticated Tabs in `HomePage`
- **File:** `fix_connect_mobile/lib/features/home/presentation/pages/home_page.dart`
- **Why:** `IndexedStack` builds all 5 tabs eagerly. Currently, `BookingsPage` and `UserProfilePage` immediately call `MyBookingsCubit.load()`, `ProfileCubit.fetchProfile()`, `AddressCubit.load()`, `ReviewsCubit.load()`, and `StatsCubit.fetchStats()` in `initState`. For a guest, those would fail with `401 Unauthorized`.
- **Changes:**
  - Check `final isGuest = authState is AuthGuest;` (use `context.watch<AuthCubit>().state`).
  - **Tab 0 (`HomeTab`) & Tab 1 (`ServicesAllPage`):** Accessible to guests (public read endpoints: `/services`, `/service-categories`, `/artisans`, `/artisans/featured`).
  - **Tab 2 (`Bookings` / `Orders`):** If `isGuest`, render a reusable `_GuestPromptView` (icon, plain message *"Sign in to see your bookings"*, large **"Sign In / Create Account"** button) instead of mounting `BookingsPage`/`MyBookingsCubit`.
  - **Tab 3 (`Messages`):** Same friendly guest prompt if `isGuest` (and in Phase 4, replace the "Coming Soon" placeholder for signed-in users).
  - **Tab 4 (`Profile`):** If `isGuest`, render `_GuestPromptView` (*"Sign in to manage your profile & addresses"*) with a **"Sign In / Create Account"** button instead of mounting `UserProfilePage` and firing profile API calls.

### Step 1.4 — Gate the "Book Now" Action on Artisan Profile
- **File:** `fix_connect_mobile/lib/features/home/presentation/widgets/artisan/artisan_booking_bar.dart`
- **Changes:**
  - When the user taps **Book Now**:
    - Check `context.read<AuthCubit>().state is AuthAuthenticated`.
    - If **not** authenticated (i.e. `AuthGuest`), show a simple bottom sheet:
      - Title: *"Sign in to book [Artisan Name]"*
      - Body: *"Create a free account in 1 minute so the artisan can send you a price and you can pay safely."*
      - Primary button: **"Sign In / Sign Up"** → pushes `AppRoutes.login` (or `signup`).
      - Secondary button: **"Not Now"** → closes sheet.
  - Also check `HomeTab` notification bell (`onNotificationTap`): if guest, show the same sign-in prompt instead of opening `NotificationsPage`.

### Step 1.5 — Verify Guest Flow
- Fresh install → Onboarding → tap **"Browse Services First"** → lands on `HomeTab` with categories & featured artisans loaded.
- Tap any category, search, open `ArtisanProfilePage` → works with zero errors.
- Tap **Bookings** or **Profile** tab → shows clean sign-in prompt, **no 401 API calls**.
- Tap **Book Now** on an artisan → prompts to sign in; after signing in, returns to home/artisan flow cleanly.

---

## Phase 2: Fix Broken Wiring & Critical Payment/Upload Bugs

**Goal:** Eliminate every dead button and broken core mechanic before adding new features.

1. **Remove Dead Social Login Buttons (for now):**
   - Hide or remove the `onTap: () {}` Google/Facebook/Apple buttons in `login_page.dart` and `signup_page.dart` until OAuth is actually integrated.
2. **Fix `EscrowPaymentPage` (`escrow_payment_page.dart`):**
   - Remove the un-converted `NGN` / `USD` currency selector if backend prices are in `NGN`.
   - Add `'banktransfer'` to `paymentOptions: 'ussd, card, banktransfer, barter, payattitude'`.
3. **Upload Job Photos in `BookingFlowPage` (`booking_flow_page.dart`):**
   - Wire `_images` into `BookingCubit.create(...)` and `BookingRemoteDataSource.createBooking(...)` (multipart upload or pre-upload) so customer problem photos actually reach the artisan.
4. **Replace Mock Data in Search & Notifications:**
   - Update `SearchResultsPage` (`search_results_page.dart`) to query the real artisans API (`ArtisansRepository`) instead of `HomeMockDatasource.getTopArtisans()`.
   - Wire `NotificationsPage` (`notifications_page.dart`) to `/notifications` API instead of `NotificationsMockDatasource`.

---

## Phase 3: Plain-Language UI/UX & Simplified Booking Flow

**Goal:** Make every screen understandable at a 5th-grade reading level with minimal typing.

1. **Replace Technical/Financial Jargon Across UI:**
   - `"Escrow Payment"` → **`"Safe Payment"`** (explain: *"We hold your money safely until the job is done"*).
   - `"Pending"` → **`"Waiting for Price"`**
   - `"Quote Sent"` → **`"Price Ready"`**
   - `"Pending Confirmation"` → **`"Confirm Job Done"`**
2. **Simplify `BookingFlowPage`:**
   - Add **Quick-Tap Issue Chips** per service category (e.g., *"Leaking pipe"*, *"Blocked drain"*) so customers can tap instead of typing long descriptions.
   - Allow adding/picking an address **inline** inside Step 2 if the user has no saved addresses yet.
3. **Combine "Accept Quote" + "Pay" into One Tap:**
   - In `BookingDetailPage`, when status is `quoteSent`, replace the 2-step flow (`Accept Quote` → `Pay into Escrow`) with a single clear CTA: **"Accept Price & Pay Safely"**.
4. **Single Prominent Next-Action Banner on `BookingDetailPage`:**
   - Show one unmistakable status card at the top telling the user in 1 sentence what is happening and what button to tap next.

---

## Phase 4: Real Communication (Call / WhatsApp + In-App Messages)

**Goal:** Let customers and artisans talk easily without dead buttons.

1. **Add `url_launcher` for 1-Tap Call & WhatsApp (MVP Bridge):**
   - On `BookingDetailPage` (once a booking is active/confirmed), show big **Call** and **WhatsApp** buttons using the other party's phone number.
2. **Fix `ArtisanBookingBar` Message Button:**
   - Either wire the **Message** button to a real chat screen backed by the API, or replace it with **Ask a Question** / **Book Now** (with Call/Chat unlocked after booking) so there are zero `onTap: () {}` buttons.
3. **Replace the `Messages` Placeholder Tab:**
   - Build the real conversations list + chat screen (or show active booking threads) using the backend messaging endpoints.

---

## Phase 5: Phone-First Auth (SMS / WhatsApp OTP)

**Goal:** Let users who don't use email sign up and log in with just their phone number.

1. **Phone + OTP Primary Login/Signup:**
   - Default to **Phone Number** input (+234) + **OTP verification** (SMS or WhatsApp).
   - Move Email + Password to a secondary `"Use Email instead"` toggle.
2. **Minimal Signup Fields:**
   - Collect only **Full Name** + **Phone Number** + **Role (Customer / Artisan)** during signup.

---

## Phase 6: Artisan Payouts, KYC Verification & Push Notifications

**Goal:** Complete the artisan side of the marketplace so artisans get paid and notified reliably.

1. **Artisan Bank Account / Payout Setup:**
   - Add a **"Bank Account for Payouts"** step in `ArtisanSetupPage` and `UserProfilePage` (Bank Name, Account Number, Account Name lookup) + a simple **Earnings** view.
2. **Artisan Verification Upload:**
   - Add ID (NIN / Voter's Card / Driver's License) + selfie upload in `ArtisanSetupPage` so the `"Verified"` badge is backed by real verification.
3. **Push Notifications (FCM):**
   - Integrate `firebase_messaging` + `flutter_local_notifications` so artisans get instant alerts for new job requests and customers get alerts when a price quote arrives.
