# Monthly Cards — Flutter Frontend Master Plan

> **Target Workspace:** `f:\FlutterProjects\m-card-flutter`  
> **Backend API:** `d:\prasad\monthlycards_node_backend` (Node.js / Express 5 REST API `/api/v1/*`)  
> **Legacy Reference:** `d:\MonthlyCards` (Android WebView client) & `c:\xampp\htdocs\MonthlyCard_Admin` (PHP Admin/API)  
> **UI Direction:** Modern component-based Flutter UI aligned with the Proposed UI mockups and [brand-identity.md](file:///d:/MonthlyCards/docs/brand-identity.md)  
> **Logo Asset:** Custom brand logo will be provided by the user and placed at `assets/images/logo.png` (clean placeholder widget active until supplied).

---

## 1. Vision & Architectural Principles

**Monthly Cards** is the operating system for water delivery vendors, distributors, drivers, and their monthly customers. Moving away from the legacy Android WebView + jQuery/Bootstrap screens (`43` HTML files), the Flutter frontend delivers:

1. **Native Performance & Modern UI:** Smooth 60fps Material 3 UI with curved blue gradient wave headers, pastel monogram customer cards, segmented report tabs, interactive bar charts, and dark-navy summary action bars matching the proposed UI mockups.
2. **Component-Based Design System (`lib/shared/widgets/`):** Reusable, strictly typed atomic & molecular UI components (`McWaveHeader`, `McTextField`, `McPhoneField`, `McDropdownField`, `McCustomerCard`, `McFabSummaryBar`, `McSegmentedTabs`, `McStatusBadge`, etc.) with zero duplicated styling across screens.
3. **Feature-First Vertical Slices (`lib/features/`):** Each business domain owns its `data/` (DTOs & API repositories), `providers/` (Riverpod state), and `presentation/` (screens & feature-local components).
4. **Full Node.js Backend Parity:** Connects exclusively to `d:\prasad\monthlycards_node_backend` (`/api/v1/*`) using JWT Bearer access + refresh rotation, Zod-aligned validation, and standardized `{ success, data, meta }` / `{ success, error }` envelopes.
5. **Phased Sub-Plan Workflow:** This master plan defines the overall blueprint. As each phase begins, a dedicated sub-plan (`plans/01_phase_1_*.md` through `plans/08_phase_8_*.md`) will be created with exact file checklists, widget specs, API contracts, and verification tests.

---

## 2. Role Scope & Navigation Architecture

The Node.js backend supports three mobile app roles (`vendor`, `driver`, `customer`; the `admin` role targets the separate Admin Web Portal):

| Role | Primary Entry & Capabilities |
| :--- | :--- |
| **Vendor** (Primary) | Full access: Dashboard KPIs, Customers, Daily Entries (Cards), Monthly/Yearly Card Grids, Orders, Collect Payments & UPI Links, Drivers & Payouts, Routes, Products & Stock, Deposits, Dispensers, Expenses, Reports (Charts + PDF/CSV), GST Invoices, Statements, Notifications, Subscription/Renew, Profile & Settings. |
| **Driver** | Field operations: Assigned Routes & Delivery Sheet, Customers (view/create, QR scan), Daily Card Entries (create), Orders (view/create/complete), Collect Payments & Payment Links, Driver Collections & Reports, Notifications, Language & Password settings. |
| **Customer** | Self-service portal: PIN setup/login, Customer Dashboard, Monthly/Yearly Card Grid, Orders (create/edit/cancel/2h remind), Payment Summary & History, Invoices & Statements (PDF), Notifications. |

### Primary Navigation Shell (Vendor & Driver)
Matching the Proposed UI screenshots while preserving full legacy operational depth:
- **Bottom Navigation Bar (4 Core Destinations):**
  1. **Customers** — Customer list, search, quick-add, status badges, QR & profile details.
  2. **Daily Entries** — Fast jar entry (`Customer`, `Date`, `Product`, `Sold`, `Empty`, `Balance`, `Share on WhatsApp`, `Update`, bottom navy `Total / Balance / +` bar).
  3. **Reports** — Segmented `Daily | Monthly | Custom` tabs, interactive bar chart, `Summary` KPIs, downloadable `Recent Reports`.
  4. **Settings** — Profile, Stock Toggle, Language Selector (`en, hi, mr, gu, kn, ta, te`), Subscription/Plan Usage, Tutorials, Support, Logout.
- **Side Navigation Drawer (`McAppDrawer`):** Quick access to all operational modules from the legacy menu (`Dashboard`, `Routes`, `Products & Stock`, `Drivers & Payouts`, `Orders`, `Collect Payment`, `Deposits`, `Dispensers`, `Expenses`, `Invoices`, `Statements`, `Inactive Customers`, `Notifications`).

---

## 3. Design System & Proposed UI Specification

### 3.1 Color Palette (`lib/app/theme/app_colors.dart`)
| Token | Hex | Usage |
| :--- | :--- | :--- |
| `primaryBlue` | `#0B5FFF` | Primary CTAs, curved headers, active tabs, focused borders |
| `primaryBlueLight` | `#2575FC` | Top-header gradient stop (`#0B5FFF` -> `#2575FC`) |
| `controlNavy` | `#071B33` | Headlines, dark summary bottom bar (`Total / Balance / +`), chart tooltip |
| `freshAqua` | `#20C7B5` | Growth highlights, secondary positive accents |
| `activeGreen` | `#16A34A` | `● Active` customer pill text/dot (`#DCFCE7` background) |
| `whatsappGreen` | `#25D366` | WhatsApp quick-share checkbox/button accent |
| `skyTint` | `#EAF4FF` | Soft icon pills, call CTA pill (`+919767713692`), selected surfaces |
| `background` | `#F5F7FA` | Scaffold background behind white cards |
| `surface` | `#FFFFFF` | Cards, bottom sheets, form containers, input fills |
| `slate` | `#4A5568` | Secondary labels, subtitles, phone numbers |
| `border` | `#E2E8F0` | Rounded pill input borders & subtle dividers |
| `danger` | `#DC2626` | Overdue/expired badges, validation errors, delete actions |
| `warning` | `#D97706` | Expiring subscription alerts, pending order states |

### 3.2 Typography (`lib/app/theme/app_typography.dart`)
- **Display / Headings:** `Plus Jakarta Sans` (SemiBold / Bold)
- **Body / Labels / Inputs:** `Inter` (Regular / Medium / SemiBold)
- **Numbers / Currency (`₹`) / Balances:** Tabular figures (`FontFeature.tabularFigures()`) for aligned KPIs, jar counts, and ledger rows.

### 3.3 Screen-by-Screen Alignment with Proposed UI Mockups
1. **Vendor Login / Driver Login (`McWaveHeader` + White Sheet):**
   - Deep blue gradient curved wave header + circular white badge logo (`Monthly Cards` + `Track • Manage • Grow`).
   - Role selector toggle (`Vendor` / `Driver` / `Customer`) cleanly integrated without cluttering the proposed Vendor Login layout.
   - Pill inputs (`Mobile Number / Email Id`, `Password` with visibility toggle), `Remember Me`, `Forgot Password?`, full-width gradient `→ Login` pill, `— OR —`, `To learn more about Monthly Cards call` + `+919767713692` tap-to-call pill, `Create Account` link.
2. **Create Account (`Vendor Register`):**
   - Same blue wave header + circular logo badge.
   - `Firm / Shop / Company Name`, `Select Country`, `Select State`, `Select City` (cascading from `/reference/*`), `Phone Number`, `Email`, `Password`, `Confirm Password`, full-width `Signup` pill, `Already have an account? Login`.
3. **Forgot Password & OTP Reset:**
   - Full blue gradient background with centered circular logo badge and elevated white rounded card (`←` back circle, `Forgot Password?`, helper copy, pill input, `Send OTP` pill, `Back to Login`) transitioning smoothly to 6-digit OTP verification and new password screens.
4. **Customers List & Add/Edit Customer:**
   - Curved blue header with menu, search toggle, and `+` button.
   - White rounded cards with pastel monogram circles (`AM`, `RK`, `SP`, `MK`, `DS`, `PK`), customer name, `+91 ...` mobile, green `● Active` pill, and chevron.
   - Add Customer screen: centered avatar placeholder with camera badge, `Customer Type` (`Normal` / `Event Organizer`), `Mobile` (`+91` + WhatsApp/Contact Picker quick action), `Name`, `City`, `Address`, `Email`, `Product`, `Rate`, `Balance Jar of Previous Date`, `Dispensers`, `Deposit`, sticky `✓ Submit` & `Cancel` pills.
5. **Daily Entries (Cards):**
   - Curved blue header with calendar quick-jump + centered customer dropdown pill (`Customer 1 v`) + QR scan shortcut.
   - Clean form rows (`Date`, `Product`, `Sold`, `Empty`, `Balance`, `Share on WhatsApp`, `Update` / `Cancel`) + bottom dark-navy floating summary bar (`Total`, `Balance`, `+`).
6. **Reports:**
   - Curved blue header with download action + `Daily | Monthly | Custom` segmented pill tabs.
   - Interactive bar chart card (`fl_chart`, `Mon`–`Sun` with dark navy value tooltip), `Summary` 3-column metrics (`Total Sold`, `Balance`, `Dispensers`), and `Recent Reports` cards with one-tap PDF/CSV download.

---

## 4. Component-Based Project Structure (`lib/`)

```text
lib/
├── main.dart                          # Bootstrap: ProviderScope, SystemChrome, error hooks
├── app/
│   ├── app.dart                       # MaterialApp.router, Theme, Localizations
│   ├── config/
│   │   ├── app_config.dart            # API base URL (--dart-define=API_BASE_URL), timeouts
│   │   └── app_constants.dart         # Support phone, storage keys, pagination defaults
│   ├── router/
│   │   ├── app_router.dart            # GoRouter with auth redirect & role-scoped ShellRoute
│   │   └── route_names.dart           # Named route constants & paths
│   └── theme/
│       ├── app_colors.dart            # Color tokens
│       ├── app_typography.dart        # Google Fonts text theme + tabular figures
│       ├── app_spacing.dart           # Radii, spacing, shadows
│       └── app_theme.dart             # Material 3 ThemeData
├── core/
│   ├── network/
│   │   ├── api_client.dart            # Dio instance, multipart upload & binary download
│   │   ├── api_endpoints.dart         # Complete /api/v1/* path constants
│   │   ├── api_response.dart          # Generic ApiResponse<T> & PaginationMeta parser
│   │   ├── auth_interceptor.dart      # JWT Bearer header + single-flight /auth/refresh
│   │   └── api_exception.dart         # Maps Dio & backend {error:{message,details}} errors
│   ├── storage/
│   │   ├── secure_storage_service.dart# Access/refresh tokens & remembered login
│   │   └── local_prefs_service.dart   # Selected language, cached user snapshot
│   ├── localization/
│   │   └── app_localizations.dart     # Runtime JSON i18n (en, hi, mr, gu, kn, ta, te)
│   ├── services/
│   │   ├── connectivity_service.dart  # Network status listener
│   │   ├── whatsapp_service.dart      # WhatsApp / Business / Share launcher
│   │   ├── upi_service.dart           # UPI intent launcher (upi://pay?...)
│   │   ├── file_download_service.dart # Authenticated PDF/CSV save, open & share
│   │   ├── contact_picker_service.dart# Native contact phone/name import
│   │   └── push_service.dart          # FCM v1 token sync contract (Phase 8)
│   └── utils/
│       ├── formatters.dart            # ₹ currency, +91 phones, ISO/display dates
│       └── validators.dart            # Form validators matching backend Zod rules
├── shared/
│   └── widgets/                       # Design System Component Library
│       ├── branding/                  # McBrandLogo (assets/images/logo.png + fallback)
│       ├── layouts/                   # McWaveHeader, McScaffold, McBottomNav, McAppDrawer
│       ├── buttons/                   # McPrimaryButton, McSecondaryButton, McFabSummaryBar
│       ├── inputs/                    # McTextField, McDropdownField, McPhoneField, McDateField, McSegmentedTabs
│       ├── cards/                     # McCustomerCard, McKpiCard, McReportListTile
│       └── feedback/                  # McStatusBadge, McEmptyState, McErrorView, McLoadingShimmer, McToast
└── features/                          # Feature Modules (data + providers + presentation)
    ├── auth/
    ├── dashboard/
    ├── customers/
    ├── cards/
    ├── products/
    ├── drivers/
    ├── routes/
    ├── orders/
    ├── payments/
    ├── assets_tracking/               # Deposits & Dispensers
    ├── expenses/
    ├── reports/
    ├── billing/                       # Invoices & Statements
    ├── notifications/
    └── settings/                      # Profile, Logo, Stock toggle, Plans/Renew, Tutorials, Help
```

---

## 5. Backend API Contract Summary (`/api/v1`)

Base URL configured via `--dart-define=API_BASE_URL=...` (defaults to `http://10.0.2.2:3000/api/v1` on Android Emulator or `http://localhost:3000/api/v1` on Web/Desktop).

| Module | Endpoints |
| :--- | :--- |
| **Auth & Session** | `POST /auth/vendor/login`, `POST /auth/vendor/register`, `POST /auth/driver/login`, `POST /auth/customer/login`, `POST /auth/customer/pin-status`, `POST /auth/customer/pin-setup`, `POST /auth/check-availability`, `POST /auth/otp/request`, `POST /auth/otp/verify`, `POST /auth/password/reset`, `POST /auth/password/change`, `POST /auth/refresh`, `POST /auth/logout`, `GET /auth/me`, `POST /auth/customer/skip-email` |
| **Reference & Config** | `GET /reference/countries`, `GET /reference/countries/:countryId/states`, `GET /reference/states/:stateId/cities`, `GET /reference/languages`, `GET /reference/tutorials`, `GET /reference/app-version`, `GET /reference/webinar`, `GET /public/app-config`, `POST /public/help` |
| **Plans & Vendor** | `GET /plans`, `GET /vendor/usage`, `GET/PATCH /vendor/profile`, `PATCH /vendor/location`, `GET/PATCH /vendor/settings/stock`, `POST/DELETE /vendor/logo` |
| **Products & Stock** | `GET /products/units`, `GET/POST /products`, `GET/PATCH /products/:id`, `PATCH /products/:id/status`, `POST /products/:id/assign-all-customers`, `GET/POST /products/:id/stock`, `PATCH/DELETE /products/:id/stock/:stockId` |
| **Customers & QR** | `GET/POST /customers`, `GET /customers/inactive`, `GET /customers/export`, `GET/PATCH /customers/:id`, `PATCH /customers/:id/status`, `GET /customers/:id/qr`, `GET/POST /customers/:id/products`, `PATCH/DELETE /customers/:id/products/:assignmentId`, `GET /qr/vendor/poster.pdf` |
| **Drivers & Routes** | `GET/POST /drivers`, `GET/PATCH /drivers/:id`, `PATCH /drivers/:id/status`, `GET /drivers/:id/collections`, `POST /drivers/collections/mark-collected`, `GET/POST /drivers/:id/payouts`, `PATCH/DELETE /drivers/:id/payouts/:payoutId`, `GET /drivers/payouts/summary`, `GET/POST /routes`, `PATCH/DELETE /routes/:id`, `GET /routes/:id/customers`, `DELETE /routes/:id/customers/:customerId` |
| **Cards (Daily Entries)** | `GET/POST /cards`, `GET /cards/preview`, `GET /cards/customer/:customerId/monthly`, `GET /cards/customer/:customerId/summary`, `GET/PATCH/DELETE /cards/:id` |
| **Orders** | `GET/POST /orders`, `GET/PATCH/DELETE /orders/:id`, `POST /orders/:id/complete`, `POST /orders/:id/remind` |
| **Payments & Links** | `GET /payments/summary`, `GET /payments/export`, `GET /payments/customer/:customerId`, `POST /payments/customer/:customerId/remind`, `PUT /payments/upi-id`, `POST /payments/links`, `GET /payments/links/:code`, `POST /payments`, `PATCH/DELETE /payments/:id` |
| **Deposits, Dispensers, Expenses** | `GET /deposits`, `PATCH /deposits/:id`, `POST /deposits/:id/return`, `GET /dispensers`, `PATCH /dispensers/:id`, `POST /dispensers/:id/collect`, `GET/POST /expenses`, `GET /expenses/suggestions`, `GET/PATCH/DELETE /expenses/:id` |
| **Dashboards, Reports, Billing** | `GET /dashboard/vendor`, `GET /dashboard/customer`, `GET /reports/cards`, `GET /reports/payments`, `GET /reports/drivers`, `GET/POST /invoices`, `GET /invoices/next-number`, `GET /invoices/preview`, `GET /invoices/:id/pdf`, `GET /statements/customer/:customerId`, `GET /statements/batch` |
| **Notifications & Telemetry** | `GET/POST /notifications`, `DELETE /notifications/:id`, `POST /notifications/cleanup`, `PUT/DELETE /notifications/device-token`, `GET /notifications/messaging-status`, `POST /notifications/test-email`, `POST /telemetry/app-download`, `POST /telemetry/app-download/link-account`, `POST /telemetry/link-click` |

---

## 6. Phased Implementation Roadmap

Each phase below will receive its own detailed sub-plan (`plans/0X_phase_X_*.md`) before implementation starts.

### Phase 1 — Project Configuration, Design System & Core Networking
- **Sub-plan:** `plans/01_phase_1_foundation_and_design_system.md` *(next)*
- **Scope:**
  - Flutter project config (`monthly_cards`, Android `minSdk 24`, app label `Monthly Cards`, assets setup).
  - Design tokens (`AppColors`, `AppTypography`, `AppSpacing`, `AppTheme`) & reusable component library (`McWaveHeader`, `McTextField`, `McDropdownField`, `McPhoneField`, `McDateField`, `McPrimaryButton`, `McSecondaryButton`, `McCustomerCard`, `McFabSummaryBar`, `McSegmentedTabs`, `McStatusBadge`, `McBrandLogo`).
  - Core `Dio` `ApiClient` with `AuthInterceptor` (JWT injection + single-flight `/auth/refresh` rotation), `ApiException` mapping, `SecureStorageService`, `LocalPrefsService`, and `GoRouter` shell skeleton.
  - Connectivity monitoring and `/health` + `/public/app-config` bootstrap check.

### Phase 2 — Authentication, Onboarding & Multi-Language i18n
- **Sub-plan:** `plans/02_phase_2_auth_onboarding_and_i18n.md`
- **Scope:**
  - Vendor Login, Driver Login, Customer Login & Customer PIN Status/Setup (`4–6` digit PIN flow).
  - Vendor Create Account (`Firm/Shop Name`, cascading `Country -> State -> City` from `/reference/*`, real-time `/auth/check-availability`, plan selection).
  - Forgot Password -> 6-digit OTP Verification -> Password Reset (`/auth/otp/request`, `/auth/otp/verify`, `/auth/password/reset`).
  - Remember Me persistence, Inactive/Suspended Account handling, Change Password, Logout.
  - Multi-language i18n engine supporting all 7 existing languages (`en`, `hi`, `mr`, `gu`, `kn`, `ta`, `te`) migrated from `d:\MonthlyCards\app\src\main\assets\i18n\*.json`.

### Phase 3 — Settings, Vendor Profile, Subscription Plans & Product Catalog
- **Sub-plan:** `plans/03_phase_3_profile_plans_and_products.md`
- **Scope:**
  - Settings hub (Profile, Business Logo upload/delete via `image_picker` + multipart `/vendor/logo`, Stock Tracking toggle `/vendor/settings/stock`, Change Language, Tutorials `/reference/tutorials`, Support `/public/help`).
  - Subscription Plans & Quota Usage screen (`/plans`, `/vendor/usage`, plan-feature gating badges matching backend `requirePlanFeature`).
  - Product Catalog CRUD (`/products`, `/products/units`), Assign-to-All-Customers, and Stock Adjustment & Stock History ledger.

### Phase 4 — Customers, Contact Import, QR Codes, Drivers & Routes
- **Sub-plan:** `plans/04_phase_4_customers_drivers_and_routes.md`
- **Scope:**
  - Customers List screen (search, active/inactive filter, pastel monogram cards, pull-to-refresh, CSV export).
  - Add/Edit Customer screen matching Proposed UI (`Normal` vs `Event Organizer`, `+91` mobile with device Contact Picker + WhatsApp badge, cascading city, product/rate/balance/dispensers/deposit, customer-product assignments).
  - Customer QR viewer/share (`/customers/:id/qr`), Vendor QR Poster PDF (`/qr/vendor/poster.pdf`), and native camera QR scanner (`mobile_scanner` replacing `ScanActivity`).
  - Drivers CRUD, Activate/Suspend, Driver Collections & Payouts (`/drivers/*`).
  - Routes CRUD, Route–Customer assignment/reordering, and Driver Delivery Sheet (`/routes/*`).

### Phase 5 — Daily Jar Entries, Monthly/Yearly Cards & Orders
- **Sub-plan:** `plans/05_phase_5_daily_cards_and_orders.md`
- **Scope:**
  - **Daily Entries screen** matching Proposed UI (Customer pill selector, QR scan lookup, Date picker, Product dropdown, `Sold`, `Empty`, auto-computed `Balance` via `/cards/preview`, `☑ Share on WhatsApp`, `Update`/`Cancel`, bottom dark navy `Total / Balance / +` summary bar).
  - **Monthly Card Grid** (calendar matrix per customer `/cards/customer/:id/monthly`) & **Yearly Card Summary** (`/cards/customer/:id/summary`), plus vendor edit/delete card entries with stock rollback.
  - **Orders module** (Upcoming & Past orders, create/edit/postpone/complete/cancel, and customer 2-hour throttled reminder `/orders/:id/remind`).

### Phase 6 — Payments, UPI Links, Deposits, Dispensers & Expenses
- **Sub-plan:** `plans/06_phase_6_payments_assets_and_expenses.md`
- **Scope:**
  - Collect Payment & Customer Payment Summary / Receivables (`/payments/summary`, `/payments/customer/:id`, CSV export, pending payment reminders).
  - Record/Edit/Delete Payment, Vendor UPI ID configuration (`/payments/upi-id`), Payment Links (`/payments/links`) + native UPI app intent launcher (`upi://pay?...`).
  - Customer Deposits (track & return) and Dispensers (track & collect).
  - Vendor Expenses CRUD with type/employee autocomplete suggestions (`/expenses/suggestions`).

### Phase 7 — Dashboard Analytics, Reports, Invoices & Statements
- **Sub-plan:** `plans/07_phase_7_dashboard_reports_and_billing.md`
- **Scope:**
  - Vendor & Customer Dashboards (`/dashboard/vendor`, `/dashboard/customer`) with stock, profit, receivables, and date-range sales KPIs.
  - **Reports screen** matching Proposed UI (`Daily | Monthly | Custom` segmented tabs, interactive `fl_chart` bar chart, `Summary` 3-column metrics, `Recent Reports` with one-tap PDF/CSV download via `FileDownloadService` for Card, Payment, and Driver reports).
  - **GST Invoices** (`/invoices/preview`, `/invoices/next-number`, persist & download A4 PDF) & **Customer Statements** (single/batch JSON & multi-month PDF).

### Phase 8 — Push Notifications, Native Polish, Telemetry & Release Hardening
- **Sub-plan:** `plans/08_phase_8_notifications_native_and_release.md`
- **Scope:**
  - Firebase Cloud Messaging (FCM v1) integration + `/notifications/device-token` registration on login & logout cleanup.
  - In-app Notification feed, compose & send notification/email, retention cleanup, messaging status diagnostics.
  - App Download & Feature Link-Click telemetry (`/telemetry/*`), version enforcement modal (`/reference/app-version`).
  - Android Play Store alignment (`applicationId` verification against `com.vendor.watervans`, release signing config, ProGuard rules, widget & integration tests, `flutter analyze` zero-issue gate).

---

## 7. Native Android & Platform Parity Checklist (from `D:\MonthlyCards`)

| Legacy Native Bridge (`MainActivity.java`) | Flutter Replacement | Phase |
| :--- | :--- | :--- |
| Camera / Gallery Base64 upload | `image_picker` + Multipart `Dio` upload | Phase 3 |
| `Call()` phone dialer | `url_launcher` (`tel:...`) | Phase 2 |
| `share_on_whatsapp()` (multi-app WA / Business) | `WhatsappService` (`https://wa.me/` + `share_plus`) | Phase 4 / 5 |
| `send_text_message()` SMS | `url_launcher` (`sms:...`) | Phase 4 |
| `openContact()` Contact Picker | `flutter_contacts` (`ContactPickerService`) | Phase 4 |
| `ScanActivity` (ZXing QR scanner) | `mobile_scanner` | Phase 4 / 5 |
| `pay_to_monthly_cards()` UPI intent | `UpiService` (`upi://pay?...`) | Phase 6 |
| `downloadpdfs()` DownloadManager | `FileDownloadService` (`Dio` + `path_provider` + `open_filex`) | Phase 7 |
| `MyFirebaseMessagingService` (FCM) | `firebase_messaging` + `flutter_local_notifications` | Phase 8 |
| `get_app_version()` / `update_app.php` | `package_info_plus` + `GET /reference/app-version` | Phase 8 |

---

## 8. Immediate Next Steps (Current Configuration)

1. Finalize Flutter project configuration in `f:\FlutterProjects\m-card-flutter` (core dependencies, `assets/images/` & `assets/i18n/` structure, Android `minSdk 24`, app name `Monthly Cards`).
2. Scaffold core app shell (`app_config.dart`, `app_colors.dart`, `app_typography.dart`, `app_theme.dart`, `api_endpoints.dart`, `mc_brand_logo.dart`, placeholder home/bootstrap).
3. Review & approve this Master Plan, then generate `plans/01_phase_1_foundation_and_design_system.md` to begin Phase 1 implementation.
