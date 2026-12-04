# Phase 3 — Vendor Profile, Subscription Plans, Tutorials, Support & Product Catalog

> **Parent Plan:** [00_master_plan.md](file:///f:/FlutterProjects/m-card-flutter/plans/00_master_plan.md)  
> **Legacy UI References:** `d:\MonthlyCards\app\src\main\assets\` (`edit_profile.html`, `product.html`, `stock_history.html`, `renew.html`, `tutorial.html`)  
> **Backend API References:** `d:\prasad\monthlycards_node_backend` (`/api/v1/vendor/*`, `/api/v1/products/*`, `/api/v1/plans`, `/api/v1/reference/tutorials`, `/api/v1/public/help`)  
> **UI Direction:** Same operational flows and data as the legacy app, rebuilt with modern component-based Material 3 UI (`McScaffold`, curved wave headers, rounded cards, modal bottom sheets, dark navy summary bars).

---

## 1. Scope & Legacy Parity

### 1.1 Vendor Profile & Logo (`edit_profile.html` -> `/vendor/*`)
- **Profile Form (`GET /vendor/profile`, `PATCH /vendor/profile`):**
  - Avatar / Business Logo circle at top with camera badge (`image_picker` gallery/camera -> `POST /vendor/logo` multipart field `logo`), plus **Preview Logo** modal & **Remove Logo** (`DELETE /vendor/logo`).
  - Plan feature check (`canUseCustomQrLogo` / `plan.features.editProfilePic`): displays clear Pro upgrade prompt if on Free/Expired plan.
  - Fields: `Vendor Name`, cascading `Country -> State -> City`, `Phone Number` (with availability check), `Email` (with availability check), `Address/Location`, `Default Rate`, `Tax No. / GST (Optional)`, `UPI ID (Optional)`, and expandable **Bank Details** (`Bank Name`, `Account No`, `IFSC`, `Branch Name`).
  - Updates `SessionNotifier` snapshot immediately on save.

### 1.2 Subscription Plans & Renew (`renew.html` -> `/plans` & `/vendor/usage`)
- Displays current plan status card (`subscriptionType`, `effectiveStatus`, `daysRemaining`, usage progress bars for Regular Customers, Event Customers, Drivers, Products, Routes).
- `Monthly Billing` vs `Annual Billing` toggle (`McSegmentedTabs`) over active plans (`GET /plans`).
- Selecting a paid plan opens the modern **Upgrade / Payment Confirmation** sheet (`sanjay@creatoactive.com` / WhatsApp `+919767713692` / UPI instructions matching `renew.html` & `login.html`), plus feature matrix comparison.

### 1.3 Product Catalog & Stock Management (`product.html`, `stock_history.html` -> `/products/*`)
- **Stock Tracking Toggle** right in the AppBar & Settings (`GET/PATCH /vendor/settings/stock` — `checkStock: true/false`).
- **Products List (`GET /products`):**
  - Search bar (`Search by Product Name`), segmented filter (`Active` | `Suspended`) + summary pill (`Total Products`, `Total Stock`).
  - Product cards displaying: product name, unit badge, `Rate` & `Pur. Rate (MRP)`, `Current Stock` (with quick `+ Add Stock` button), `Today Empty Cans`, `Default` star badge, and overflow actions (`Edit`, `Stock History`, `Assign to All Customers`, `Suspend/Remove` or `Activate`).
- **Add / Edit Product Bottom Sheet (`POST /products`, `PATCH /products/:id`):**
  - `Select Unit` (`GET /products/units?professionType=water`), `Product Name`, `Rate`, `Pur. Rate / MRP`, `Initial Stock` (on create), `Set as Default Product` switch.
- **Assign to All Customers (`POST /products/:id/assign-all-customers`):**
  - Optional default `deposit`, `dispenser`, `balance` inputs -> bulk-assigns product to active customers not yet assigned.
- **Stock History Screen (`GET /products/:id/stock`, `POST/PATCH/DELETE /products/:id/stock`):**
  - Lists dated stock ledger entries with Edit/Delete actions, `+ Add Stock` modal (`stock` delta + `stockDate` picker), search by date, and bottom dark-navy `McFabSummaryBar` (`Current Stock`, `Total Added`, `+`).

### 1.4 How to Use / Tutorials & Help Support (`tutorial.html` -> `/reference/tutorials`, `/public/help`)
- **Tutorials (`GET /reference/tutorials`):** Searchable list of video tutorial cards (thumbnail, title, tap to open YouTube/video URL via `LauncherService`).
- **Help & Support (`POST /public/help`):** Clean contact support form (`Name`, `Mobile`, `Email`, `Topic`, `Message`) plus quick `Call +919767713692` and `WhatsApp` buttons.

---

## 2. Files to Create & Update

### 2.1 Packages
- [x] Add `image_picker` to `pubspec.yaml` for Gallery/Camera vendor logo selection.

### 2.2 Settings, Profile, Plans, Tutorials & Help (`lib/features/settings/`)
- [x] `lib/features/settings/data/models/vendor_profile_models.dart` — `VendorProfile`, `PlanFeatures`, `PlanLimits`, `TutorialItem`.
- [x] `lib/features/settings/data/repositories/vendor_settings_repository.dart` — Profile CRUD, logo upload/delete, stock setting toggle, tutorials, help query.
- [x] `lib/features/settings/providers/settings_providers.dart` — `vendorProfileProvider`, `stockSettingProvider`, `tutorialsProvider`, `vendorSettingsControllerProvider`.
- [x] `lib/features/settings/presentation/edit_profile_screen.dart`
- [x] `lib/features/settings/presentation/subscription_plans_screen.dart`
- [x] `lib/features/settings/presentation/tutorials_screen.dart`
- [x] `lib/features/settings/presentation/help_support_screen.dart`

### 2.3 Products & Stock (`lib/features/products/`)
- [x] `lib/features/products/data/models/product_models.dart` — `ProductUnit`, `VendorProduct`, `ProductsListResult`, `StockHistoryEntry`, `ProductStockHistory`.
- [x] `lib/features/products/data/repositories/product_repository.dart` — Units, products list/CRUD/status, assign-all-customers, stock CRUD & history.
- [x] `lib/features/products/providers/product_providers.dart` — `productsProvider`, `productUnitsProvider`, `productStockHistoryProvider`, `productControllerProvider`.
- [x] `lib/features/products/presentation/products_screen.dart`
- [x] `lib/features/products/presentation/product_form_sheet.dart`
- [x] `lib/features/products/presentation/stock_history_screen.dart`

### 2.4 Wiring & Tests
- [x] Update `lib/core/network/api_endpoints.dart` (add product status/assign-all/stockId helpers if needed).
- [x] Update `lib/app/router/route_names.dart` and `lib/app/router/app_router.dart` (wire `EditProfileScreen`, `SubscriptionPlansScreen`, `ProductsScreen`, `StockHistoryScreen`, `TutorialsScreen`, `HelpSupportScreen` into Drawer & Settings Hub).
- [x] Unit & widget tests for `VendorProfile`, `ProductModels`, `ProductRepository`, `VendorSettingsRepository`, `ProductsScreen`, `StockHistoryScreen`, `EditProfileScreen`, and `SubscriptionPlansScreen`.
