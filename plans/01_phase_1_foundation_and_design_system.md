# Phase 1 — Project Configuration, Design System & Core Networking

> **Parent Plan:** [00_master_plan.md](file:///f:/FlutterProjects/m-card-flutter/plans/00_master_plan.md)  
> **Phase Goal:** Establish the production Flutter foundation: secure token storage, `Dio` networking with single-flight JWT refresh rotation, `GoRouter` navigation shell, and the reusable component-based UI library aligned with the Proposed UI mockups.

---

## 1. Deliverables Checklist

### 1.1 Core Storage & Utilities
- [x] `lib/core/storage/secure_storage_service.dart` — `FlutterSecureStorage` wrapper for `accessToken`, `refreshToken`, `rememberMe`.
- [x] `lib/core/storage/local_prefs_service.dart` — `SharedPreferences` wrapper for `languageCode`, `userSnapshot`, and app flags.
- [x] `lib/core/utils/formatters.dart` — `₹` currency formatting, `+91` phone formatting, ISO/display date formatting, monogram initials.
- [x] `lib/core/utils/validators.dart` — Reusable form validators aligned with backend Zod schemas.
- [x] `lib/core/services/connectivity_service.dart` — Online/offline stream provider via `connectivity_plus`.

### 1.2 Core Networking (`Dio` + Node.js API v1)
- [x] `lib/core/network/api_response.dart` — Typed parser for `{ success: true, data, meta }` and pagination metadata.
- [x] `lib/core/network/api_exception.dart` — Maps `DioException` and backend `{ success: false, error: { message, details } }` into typed `ApiException`.
- [x] `lib/core/network/auth_interceptor.dart` — Injects `Authorization: Bearer <token>`; handles `401` via single-flight `Completer` lock calling `POST /auth/refresh` (`{ refreshToken }`), updating tokens, and retrying queued requests.
- [x] `lib/core/network/api_client.dart` — Central `Dio` client with JSON, multipart upload, and binary download helpers + Riverpod provider.

### 1.3 Reusable Component Library (`lib/shared/widgets/`)
- [x] **Layouts:** `McWaveHeader` (Auth hero wave + AppBar wave), `McScaffold`, `McBottomNav` (`Customers`, `Daily Entries`, `Reports`, `Settings`), `McAppDrawer` (role-scoped drawer).
- [x] **Buttons:** `McPrimaryButton` (gradient pill + loading state), `McSecondaryButton`, `McFabSummaryBar` (dark navy `Total / Balance / +` bar).
- [x] **Inputs:** `McTextField`, `McPhoneField` (`+91` + action icon), `McDropdownField`, `McDateField`, `McSegmentedTabs` (`Daily | Monthly | Custom`).
- [x] **Cards:** `McCustomerCard` (pastel monogram, mobile, `● Active` badge, chevron), `McKpiCard`, `McReportListTile`.
- [x] **Feedback:** `McStatusBadge`, `McEmptyState`, `McErrorView`, `McLoadingShimmer`, `McToast`.

### 1.4 Routing & App Shell
- [x] `lib/app/router/route_names.dart` — Route paths & names for Auth, 4-tab main shell, and secondary modules.
- [x] `lib/app/router/session_notifier.dart` — Reactive session state (`unauthenticated` / `authenticated` + role) driving `GoRouter` redirects.
- [x] `lib/app/router/app_router.dart` — `GoRouter` with `StatefulShellRoute.indexedStack` for the 4 bottom tabs and Phase 1 Design System preview screen.
- [x] `lib/app/app.dart` & `lib/main.dart` — Wired with `ProviderScope`, `SharedPreferences` override, and `MaterialApp.router`.

---

## 2. Backend Contract Notes (Verified Against `monthlycards_node_backend`)

- **Success Envelope:** `{ "success": true, "data": <T>, "meta": { ... } }` (`src/utils/apiResponse.js`)
- **Error Envelope:** `{ "success": false, "error": { "message": "...", "details": ... } }` (`src/middlewares/errorHandler.js`)
- **Token Refresh:** `POST /api/v1/auth/refresh` with `{ "refreshToken": "..." }` returns `{ "success": true, "data": { "accessToken": "...", "refreshToken": "..." } }` (`src/services/auth.service.js`).
- **Session Expiry:** If `/auth/refresh` fails with `401`/`403`, clear secure tokens and redirect cleanly to Login.

---

## 3. Verification Plan
1. `flutter analyze` passes with 0 warnings/errors.
2. Unit tests pass for `ApiResponse`, `ApiException`, `Formatters`, `Validators`, and `AuthInterceptor` (401 -> refresh -> retry & refresh-failure clearing tokens).
3. Widget tests pass for `McWaveHeader`, `McPrimaryButton`, `McCustomerCard`, `McSegmentedTabs`, `McFabSummaryBar`, `McTextField`, and `MonthlyCardsApp` router boot.
