# Phase 2 — Authentication, Onboarding, Multi-Language i18n & Role-Scoped Menus

> **Parent Plan:** [00_master_plan.md](file:///f:/FlutterProjects/m-card-flutter/plans/00_master_plan.md)  
> **Legacy UI & Menu References:** `d:\MonthlyCards\app\src\main\assets\` (`login.html`, `logintype.html`, `forgotpassword.html`, `update_password.html`, `js/menu.js`, `js/i18n.js`, `i18n/*.json`)  
> **Backend API References:** `d:\prasad\monthlycards_node_backend` (`/api/v1/auth/*`, `/api/v1/reference/*`, `/api/v1/plans`, `/api/v1/vendor/usage`)  
> **UI Direction:** Modern component-based Flutter UI matching the 3 Proposed UI mockups (blue gradient wave header, circular logo badge, rounded pill inputs, floating white cards) while preserving 100% of the legacy data, flows, and menu structure.

---

## 1. Scope & Exact Data Parity

### 1.1 Supported User Roles & Entry Flows
1. **Vendor (Primary):**
   - Login via Mobile Number or Email + Password (`POST /auth/vendor/login`).
   - Self-Registration ("Create Account") with cascading Geo (`Country -> State -> City`), real-time uniqueness checks (`/auth/check-availability`), optional Plan selection (`GET /plans` with Monthly/Annual toggle), and Welcome WhatsApp trigger server-side (`POST /auth/vendor/register`).
   - Forgot Password -> 6-digit OTP (`WhatsApp` for phone, `Email` for email) -> Reset Password.
2. **Driver:**
   - Login via Mobile Number + Password (`POST /auth/driver/login`).
   - Forgot Password -> OTP -> Reset Password (`userType: 'driver'`).
   - Scoped drawer menu matching legacy `.remove_menu` filtering in `js/menu.js` + `app.min.js`.
3. **Customer:**
   - Mobile Number lookup (`POST /auth/customer/pin-status`) -> if `hasPin == false`, routes cleanly to initial 4–6 digit PIN setup (`POST /auth/customer/pin-setup`); if `hasPin == true`, authenticates via `POST /auth/customer/login`.
   - Forgot Password / PIN -> OTP -> Reset (`userType: 'customer'`).

### 1.2 Offline Multi-Language i18n (7 Languages from `d:\MonthlyCards`)
Migrate all 7 JSON translation catalogs (`en`, `hi`, `mr`, `gu`, `ta`, `te`, `kn`) into `assets/i18n/` and load them via `AppLocalizations` + Riverpod `localeProvider`:
- `en` — English
- `hi` — Hindi (हिन्दी)
- `mr` — Marathi (मराठी)
- `gu` — Gujarati (ગુજરાતી)
- `ta` — Tamil (தமிழ்)
- `te` — Telugu (తెలుగు)
- `kn` — Kannada (ಕನ್ನಡ)

Fallback rule: If a key is missing in the active regional catalog, automatically fall back to `en.json`, then to a human-readable default.

---

## 2. Screen-by-Screen Modern UI Blueprint (Matching Proposed Images)

### 2.1 Login Screen (`lib/features/auth/presentation/login_screen.dart`)
Matches **Proposed UI Image 2 (Left)**:
- **Header:** `McWaveHeroHeader` (`Monthly Cards`, `Track • Manage • Grow`, circular `McBrandLogo`).
- **Role Switcher Pill:** Clean `McSegmentedTabs` (`Vendor` | `Driver` | `Customer`) directly under `"Enter your details to continue"` so all 3 roles share one sleek cardless white sheet without clutter.
- **Form Fields:**
  - `Vendor` mode: `Mobile Number / Email Id` (`McTextField`) + `Password` (`isPassword: true`).
  - `Driver` mode: `Mobile Number` (`McPhoneField` / `McTextField`) + `Password`.
  - `Customer` mode: Step 1 enters `Mobile Number` -> checks `/auth/customer/pin-status`; if `hasPin == false`, shows `Create 4-6 Digit PIN` + `Confirm PIN` (`pin-setup`); if `hasPin == true`, shows `Enter PIN / Password` (`customer/login`).
- **Controls:** `☑ Remember Me` checkbox + `Forgot Password?` link + full-width gradient `→ Login` (`McPrimaryButton`).
- **Footer:** `— OR —`, `"To learn more about Monthly Cards call"`, soft pill `+919767713692` (launches phone dialer via `url_launcher`), `"Don't have an account? Create Account"` link, and subtle top-right language globe pill on the wave header so users can switch language right from Login.

### 2.2 Create Account Screen (`lib/features/auth/presentation/register_screen.dart`)
Matches **Proposed UI Image 2 (Right)** + `login.html` Create Account & Select Plan flow:
- **Header:** `McWaveHeroHeader` (compact mode) with back button.
- **Step 1 — Business & Location Details:**
  - `Firm / Shop / Company Name` (`name`)
  - `Select Country` (`GET /reference/countries`, pre-selects `India` if found, updates `contactCode` & currency)
  - `Select State` (`GET /reference/countries/:countryId/states`)
  - `Select City` (`GET /reference/states/:stateId/cities`)
  - `Phone Number` (`McPhoneField` with live country dial code + debounced `/auth/check-availability`)
  - `Email` (`McTextField` + debounced `/auth/check-availability`)
  - `Password` & `Confirm Password`
  - `Signup` pill button (`McPrimaryButton`)
  - Footer: `Already have an account? Login`
- **Step 2 — Plan Selection (Optional / India Paid Plans, matching `login.html#select_plan`):**
  - Displays plans from `GET /plans?country=<countryName>` with `Monthly` / `Annual` toggle, or `Start with Free 20-Day Trial` CTA calling `POST /auth/vendor/register`.
  - For paid plans, displays payment instructions/UPI confirmation sheet (`sanjay@creatoactive.com` / WhatsApp `+919767713692`, matching `login.html`) and reference number input (`refNo`) before completing registration.

### 2.3 Forgot Password & OTP Reset (`lib/features/auth/presentation/forgot_password_screen.dart`)
Matches **Proposed UI Image 3** + `forgotpassword.html`:
- **Visual Layout:** Full-screen blue gradient (`AppColors.headerGradient`) with centered `McBrandLogo`, `"Monthly Cards"`, `"Track • Manage • Grow"`, and a floating white rounded card (`radiusLg`).
- **3-Step Smooth Card Flow:**
  1. **Request OTP:** Circular `←` back button, `"Forgot Password?"`, helper text, role selector badge (`Vendor / Driver / Customer`), `Enter Mobile Number/Email Id` pill input, `Send OTP` button (`POST /auth/otp/request`), `— OR —`, `Back to Login`.
  2. **Verify OTP:** Shows channel hint (`"Please check WhatsApp for OTP"` or `"Please check your email for OTP"`) + masked target (`maskedTarget`) + expiry countdown, 6-digit OTP input, `Verify OTP` (`POST /auth/otp/verify`), and `Resend OTP` action.
  3. **Set New Password:** `New Password` + `Confirm Password`, `Set New Password` (`POST /auth/password/reset`), success toast + return to Login.

### 2.4 Update Password Screen (`lib/features/auth/presentation/change_password_screen.dart`)
Matches `update_password.html` inside the modern `McScaffold`:
- `Enter Existing Password`, `New Password`, `Confirm Password`, `Update` (`POST /auth/password/change`).

### 2.5 Role-Scoped Drawer & Menu Architecture (`lib/shared/widgets/layouts/mc_app_drawer.dart`)
Exact menu structure & count/Pro badges mapped from `d:\MonthlyCards\app\src\main\assets\js\menu.js`:

| Menu Section | Vendor | Driver | Customer | Notes / Phase Target |
| :--- | :---: | :---: | :---: | :--- |
| **Dashboard** | ✓ | ✓ | ✓ | Phase 7 (`/dashboard`) |
| **Cards (Daily Entries)** | ✓ | ✓ | ✓ | Phase 5 (Bottom Tab 2) |
| **Routes** (`routeCount`) | ✓ | — | — | Phase 4 |
| **My Products** | ✓ | — | — | Phase 3 |
| **Customers** (`customerCount`) | ✓ | ✓ | — | Phase 4 (Bottom Tab 1) |
| **Drivers** (`driverCount` -> Add Driver, Driver Payment) | ✓ | — | — | Phase 4 |
| **Collect Payment / Payment Collected** | ✓ | ✓ (`Payment Collected`) | ✓ (`Payments`) | Phase 6 |
| **Orders** (`orderCount` -> Upcoming Orders, Past Orders) | ✓ | ✓ | ✓ | Phase 5 |
| **Payment** (Payment, Edit Payment) | ✓ | — | — | Phase 6 |
| **Reports** (Daily, Date Wise, Daily Payment, Date Wise Payment) | ✓ | — | — | Phase 7 (Bottom Tab 3) |
| **Driver Reports** (Daily Driver, Date Wise Driver, Daily/Date Wise Received) | ✓ | — | — | Phase 7 |
| **Invoice** (`Pro/Expired` badge) | ✓ | — | ✓ | Phase 7 |
| **Statement** (`Pro/Expired` badge) | ✓ | — | ✓ | Phase 7 |
| **More** (Expenses, Dispensers, Deposit, Notification, Inactive Users, Rate Us, How to Use) | ✓ (all) | ✓ (Notification, Inactive Users, Rate Us, How to Use) | ✓ (Notification, How to Use) | Phases 3–8 |
| **Profile** (Edit Profile, Update Password) | ✓ | ✓ (Update Password) | ✓ (Update Password) | Phase 2 & 3 |
| **Renew / Switch to Pro** (`days to go` / `Expired`) | ✓ | — | — | Phase 3 |
| **Change Language** (7 languages modal) | ✓ | ✓ | ✓ | Phase 2 |
| **Logout** | ✓ | ✓ | ✓ | Phase 2 (`POST /auth/logout`) |
| **Call Us +919767713692** | ✓ | ✓ | ✓ | Phase 2 (`tel:+919767713692`) |

---

## 3. Code Architecture & Files to Create/Update

### 3.1 Localization & Native Launchers
- [x] `assets/i18n/{en,hi,mr,gu,ta,te,kn}.json` (copied cleanly from `d:\MonthlyCards\app\src\main\assets\i18n\`).
- [x] `lib/core/localization/app_localizations.dart` — Runtime asset JSON loader + `LocaleNotifier` + `tr(key, fallback)` helper.
- [x] `lib/core/services/launcher_service.dart` — Phone dialer (`tel:+919767713692`), WhatsApp URL launcher, external link/Play Store launcher.
- [x] `lib/shared/widgets/dialogs/language_picker_sheet.dart` — Clean modern bottom sheet to switch between the 7 languages with native script labels.

### 3.2 Reference & Auth Data Layer
- [x] `lib/features/auth/data/models/auth_models.dart` — `AuthUser`, `AuthSession`, `CustomerPinStatus`, `OtpRequestResult`, `SubscriptionPlan`, `VendorUsageSummary`.
- [x] `lib/features/auth/data/models/geo_models.dart` — `CountryItem`, `StateItem`, `CityItem`, `LanguageOption`.
- [x] `lib/features/auth/data/repositories/reference_repository.dart` — Countries, states, cities, languages, plans.
- [x] `lib/features/auth/data/repositories/auth_repository.dart` — Vendor/Driver/Customer login, Customer PIN status & setup, Vendor register, Check availability, OTP request/verify/reset, Change password, Me, Logout.

### 3.3 Auth Providers & Session Integration
- [x] `lib/app/router/session_notifier.dart` — Enhanced to hold `AuthUser?`, `VendorUsageSummary?`, startup token hydration (`/auth/me`), and `logout()` calling `/auth/logout` + clearing storage.
- [x] `lib/features/auth/providers/auth_providers.dart` — `loginControllerProvider`, `registerControllerProvider`, `forgotPasswordControllerProvider`, `changePasswordControllerProvider`, `geoCascadeProviders` (countries/states/cities/plans).

### 3.4 Auth Screens & Role-Scoped Menu Shell
- [x] `lib/features/auth/presentation/login_screen.dart` (replaces `phase1_login_preview_screen.dart`)
- [x] `lib/features/auth/presentation/register_screen.dart`
- [x] `lib/features/auth/presentation/forgot_password_screen.dart`
- [x] `lib/features/auth/presentation/change_password_screen.dart`
- [x] `lib/shared/widgets/layouts/mc_app_drawer.dart` — Upgraded to support expandable submenu groups (`McDrawerGroup`) + live count/Pro badges.
- [x] `lib/app/router/app_router.dart` & `lib/app/router/route_names.dart` — Wired with `/login`, `/register`, `/forgot-password`, `/change-password`, full role-scoped drawer menu matching `menu.js`, and Settings quick-access (`Change Language`, `Update Password`, `Call Support`, `Logout`).

---

## 4. Verification Plan
1. `flutter analyze` passes with 0 issues.
2. Unit tests cover `AuthModels` / `GeoModels` JSON parsing, `AuthRepository` & `ReferenceRepository` API payload/endpoint contracts, and `AppLocalizations` 7-language fallback behavior.
3. Widget tests cover `LoginScreen` (Vendor/Driver/Customer role switching + validation), `RegisterScreen` (cascading dropdowns + password confirmation), `ForgotPasswordScreen` (3-step OTP flow), `ChangePasswordScreen`, and `LanguagePickerSheet`.
4. All Phase 1 + Phase 2 tests pass cleanly (`flutter test`).
