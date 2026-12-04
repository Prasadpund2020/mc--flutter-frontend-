# Phase 8: Notifications, Push Sync, Telemetry, Version Check & Release Hardening

> **Goal:** Complete the final phase of Monthly Cards Flutter with Notification Feed & Compose/Cleanup (`/api/v1/notifications/*`), Messaging Diagnostics & Test Email, Device Token Registration (`PUT/DELETE /notifications/device-token`), Telemetry (`POST /telemetry/*`), App Version Update Check (`/reference/app-version`), Webinar/Promo check, and Android Play Store release alignment (`applicationId = "com.vendor.watervans"`, permissions & ProGuard rules).

---

## 1. Backend API Support vs Legacy APK Parity

| Feature Area | Legacy APK (`d:\MonthlyCards`) | Node.js Backend (`/api/v1/*`) | Flutter Phase 8 Implementation |
| :--- | :--- | :--- | :--- |
| **In-App Notifications** | `notification.html` (`search`, list feed, `show_vendor/driver/customer`) | `GET /notifications` (`customerId`, `type`, `page`, `limit`), `POST /notifications` (`sendEmail`, `sendPush`), `DELETE /notifications/:id`, `POST /notifications/cleanup` (`retentionDays`) | `NotificationsScreen`: Role-scoped notification feed, search filter, type badges (`wallet`, `card-visit`, `check-list`, `alert`), swipe/button delete, Vendor `Cleanup Old` dialog & `Compose` sheet (`showCustomer`, `sendEmail`, `sendPush`) |
| **Messaging Diagnostics & Email** | Backend admin config | `GET /notifications/messaging-status`, `POST /notifications/test-email` | Vendor-only `Messaging Diagnostics Sheet` inside Notifications/Settings displaying Email/WhatsApp/FCM status & Test Email sender |
| **Push Token Sync** | `MyFirebaseMessagingService.java` -> `gcm` token | `PUT /notifications/device-token`, `DELETE /notifications/device-token` | `PushSyncService` (`registerDeviceToken`, `clearDeviceToken`) wired cleanly to session lifecycle (FCM-plugin-ready without crashing when `google-services.json` is absent) |
| **Telemetry & Version Check** | `get_app_version()`, `link_analytics()`, download tracking | `GET /reference/app-version`, `GET /reference/webinar`, `POST /telemetry/app-download`, `POST /telemetry/app-download/link-account`, `POST /telemetry/link-click` | `TelemetryRepository` + `AppUpdateService` (`package_info_plus` build number check + Play Store upgrade prompt + silent `trackLinkClick`) |
| **Android Release Hardening** | `applicationId "com.vendor.watervans"`, permissions & proguard | N/A | Align `android/app/build.gradle.kts` `applicationId = "com.vendor.watervans"`, add `POST_NOTIFICATIONS` & `sms`/`mailto` intents in `AndroidManifest.xml`, add `android/app/proguard-rules.pro` |

---

## 2. File Implementation Checklist

### Endpoints, Dependencies & Core Services
- [x] Add `package_info_plus` to `pubspec.yaml`
- [x] Add parameterized Notification (`notificationById`, `notificationsCleanup`, `notificationMessagingStatus`, `notificationTestEmail`), Reference (`appVersion`, `webinar`), and Telemetry (`telemetryLinkAppDownload`) constants in `lib/core/network/api_endpoints.dart`
- [x] Build `lib/features/notifications/` (`data/models/notification_models.dart`, `data/repositories/notification_repository.dart`, `providers/notification_providers.dart`, `presentation/notifications_screen.dart`)
- [x] Build `lib/features/notifications/data/repositories/telemetry_repository.dart` & `core/services/app_update_service.dart`

### Routing & Release Alignment
- [x] Add `notifications` (`/notifications`) route in `lib/app/router/route_names.dart` and wire Drawer `Notification` + Header bell action + `AppUpdateService` check in `lib/app/router/app_router.dart`
- [x] Align `android/app/build.gradle.kts` (`applicationId = "com.vendor.watervans"`), `android/app/src/main/AndroidManifest.xml` (`POST_NOTIFICATIONS`, `sms`/`mailto` `<queries>`), and `android/app/proguard-rules.pro`

### Verification
- [x] Unit/repository & widget tests (`test/features/notifications/phase8_models_and_repos_test.dart`, `test/features/notifications/phase8_screens_test.dart`)
- [x] Run `flutter analyze` (0 issues) and full `flutter test` suite (100% pass)
